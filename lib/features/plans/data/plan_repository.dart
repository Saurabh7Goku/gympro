import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:uuid/uuid.dart';

class PlanRecord {
  const PlanRecord({
    required this.id,
    required this.payload,
    required this.status,
    required this.revision,
    required this.pending,
  });
  final String id;
  final Map<String, dynamic> payload;
  final String status;
  final int revision;
  final bool pending;
}

abstract interface class PlanRepository {
  Stream<List<PlanRecord>> watchPlans(String uid);
  Future<String> saveProposal(String uid, Map<String, dynamic> plan);
  Future<void> accept(String uid, String id, int expectedRevision);
  Future<String> reviseCalendar({
    required String uid,
    required String planId,
    required int expectedRevision,
    required Map<String, Map<String, dynamic>> overrides,
  });
}

class FirestorePlanRepository implements PlanRepository {
  FirestorePlanRepository(this._firestore);
  final FirebaseFirestore _firestore;
  static const _uuid = Uuid();
  CollectionReference<Map<String, dynamic>> _plans(String uid) =>
      _firestore.collection('users').doc(uid).collection('plans');

  @override
  Stream<List<PlanRecord>> watchPlans(String uid) =>
      _plans(uid)
          .orderBy('createdAt', descending: true)
          .limit(20)
          .snapshots(includeMetadataChanges: true)
          .map(
            (snapshot) => snapshot.docs
                .map((doc) {
                  final raw = doc.data();
                  final payload = Map<String, dynamic>.from(
                    raw['payload'] as Map? ?? const {},
                  );
                  return PlanRecord(
                    id: doc.id,
                    payload: payload,
                    status: payload['status'] as String? ?? 'unknown',
                    revision: raw['revision'] as int? ?? 0,
                    pending: doc.metadata.hasPendingWrites,
                  );
                })
                .toList(growable: false),
          );

  @override
  Future<String> saveProposal(String uid, Map<String, dynamic> plan) async {
    final id = _uuid.v4();
    final now = DateTime.now().toUtc();
    await _plans(uid).doc(id).set({
      'schemaVersion': 1,
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
      'clientUpdatedAt': Timestamp.fromDate(now),
      'revision': 0,
      'payload': {...plan, 'id': id, 'status': 'proposed'},
    });
    return id;
  }

  @override
  Future<void> accept(String uid, String id, int expectedRevision) async {
    final planRef = _plans(uid).doc(id);
    final userRef = _firestore.collection('users').doc(uid);
    await _firestore.runTransaction((transaction) async {
      final snapshot = await transaction.get(planRef);
      final userSnapshot = await transaction.get(userRef);
      if (!snapshot.exists)
        throw StateError('This proposed plan no longer exists.');
      final raw = snapshot.data()!;
      final revision = raw['revision'] as int? ?? 0;
      final oldPayload = Map<String, dynamic>.from(
        raw['payload'] as Map? ?? const {},
      );
      if (revision != expectedRevision || oldPayload['status'] != 'proposed')
        throw StateError(
          'This plan changed. Reload and review the latest version.',
        );
      final oldActiveId = userSnapshot.data()?['activePlanId'] as String?;
      DocumentSnapshot<Map<String, dynamic>>? previousPlanSnapshot;
      DocumentReference<Map<String, dynamic>>? previousPlanRef;
      if (oldActiveId != null && oldActiveId != id) {
        previousPlanRef = _plans(uid).doc(oldActiveId);
        previousPlanSnapshot = await transaction.get(previousPlanRef);
      }
      final payload = {...oldPayload, 'status': 'accepted', 'planVersion': 1};
      if (previousPlanSnapshot?.exists == true && previousPlanRef != null) {
        final previousRaw = previousPlanSnapshot!.data()!;
        final previousPayload = Map<String, dynamic>.from(
          previousRaw['payload'] as Map? ?? const {},
        );
        transaction.update(previousPlanRef, {
          'payload': {...previousPayload, 'status': 'superseded'},
          'revision': (previousRaw['revision'] as int? ?? 0) + 1,
          'updatedAt': FieldValue.serverTimestamp(),
        });
      }
      transaction.update(planRef, {
        'payload': payload,
        'revision': revision + 1,
        'updatedAt': FieldValue.serverTimestamp(),
      });
      transaction.update(userRef, {
        'activePlanId': id,
        'activePlanVersion': 1,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    });
  }

  @override
  Future<String> reviseCalendar({
    required String uid,
    required String planId,
    required int expectedRevision,
    required Map<String, Map<String, dynamic>> overrides,
  }) async {
    if (overrides.length > 84)
      throw ArgumentError('Plan calendar has too many overrides.');
    final id = _uuid.v4();
    final planRef = _plans(uid).doc(planId);
    final nextRef = _plans(uid).doc(id);
    final userRef = _firestore.collection('users').doc(uid);
    final now = DateTime.now().toUtc();
    await _firestore.runTransaction((transaction) async {
      final snapshot = await transaction.get(planRef);
      final userSnapshot = await transaction.get(userRef);
      if (!snapshot.exists) throw StateError('This plan no longer exists.');
      final raw = snapshot.data()!;
      final revision = (raw['revision'] as num?)?.toInt() ?? 0;
      final payload = Map<String, dynamic>.from(
        raw['payload'] as Map? ?? const {},
      );
      if (revision != expectedRevision ||
          payload['status'] != 'accepted' ||
          userSnapshot.data()?['activePlanId'] != planId) {
        throw StateError(
          'This plan changed. Reload the active calendar before editing it.',
        );
      }
      final nextVersion = ((payload['planVersion'] as num?)?.toInt() ?? 1) + 1;
      final nextPayload = <String, dynamic>{
        ...payload,
        'status': 'accepted',
        'planVersion': nextVersion,
        'parentPlanId': planId,
        'calendarOverrides': overrides,
      };
      transaction.update(planRef, {
        'payload': {...payload, 'status': 'superseded'},
        'revision': revision + 1,
        'updatedAt': FieldValue.serverTimestamp(),
      });
      transaction.set(nextRef, {
        'schemaVersion': raw['schemaVersion'] ?? 1,
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
        'clientUpdatedAt': Timestamp.fromDate(now),
        'revision': 0,
        'payload': nextPayload,
      });
      transaction.update(userRef, {
        'activePlanId': id,
        'activePlanVersion': nextVersion,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    });
    return id;
  }
}
