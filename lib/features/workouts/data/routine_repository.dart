import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:uuid/uuid.dart';

class RoutineRecord {
  const RoutineRecord({
    required this.id,
    required this.name,
    required this.exerciseIds,
    required this.revision,
    required this.pending,
  });
  final String id;
  final String name;
  final List<String> exerciseIds;
  final int revision;
  final bool pending;
}

abstract interface class RoutineRepository {
  Stream<List<RoutineRecord>> watch(String uid);
  Future<RoutineRecord> save(
    String uid, {
    String? id,
    int? expectedRevision,
    required String name,
    required List<String> exerciseIds,
  });
  Future<void> delete(String uid, String id);
}

class FirestoreRoutineRepository implements RoutineRepository {
  FirestoreRoutineRepository(this._firestore);
  final FirebaseFirestore _firestore;
  static const _uuid = Uuid();
  CollectionReference<Map<String, dynamic>> _routines(String uid) =>
      _firestore.collection('users').doc(uid).collection('routines');

  @override
  Stream<List<RoutineRecord>> watch(String uid) =>
      _routines(uid)
          .orderBy('createdAt', descending: true)
          .limit(50)
          .snapshots(includeMetadataChanges: true)
          .map(
            (snapshot) => snapshot.docs
                .map((doc) {
                  final raw = doc.data();
                  final payload = raw['payload'] as Map? ?? const {};
                  return RoutineRecord(
                    id: doc.id,
                    name: payload['name'] as String? ?? 'Routine',
                    exerciseIds: List<String>.from(
                      payload['exerciseIds'] as List? ?? const [],
                    ),
                    revision: raw['revision'] as int? ?? 0,
                    pending: doc.metadata.hasPendingWrites,
                  );
                })
                .toList(growable: false),
          );

  @override
  Future<RoutineRecord> save(
    String uid, {
    String? id,
    int? expectedRevision,
    required String name,
    required List<String> exerciseIds,
  }) async {
    if (name.trim().isEmpty || name.length > 80)
      throw ArgumentError('Routine name must contain 1–80 characters.');
    if (exerciseIds.isEmpty ||
        exerciseIds.length > 30 ||
        exerciseIds.toSet().length != exerciseIds.length)
      throw ArgumentError('A routine needs 1–30 unique exercises.');
    final ref = _routines(uid).doc(id ?? _uuid.v4());
    final now = DateTime.now().toUtc();
    await _firestore.runTransaction((transaction) async {
      final snapshot = await transaction.get(ref);
      if (snapshot.exists) {
        final raw = snapshot.data()!;
        final revision = raw['revision'] as int? ?? 0;
        if (expectedRevision == null || revision != expectedRevision)
          throw StateError(
            'This routine changed on another device. Reload before saving.',
          );
        transaction.update(ref, {
          'payload': {'name': name.trim(), 'exerciseIds': exerciseIds},
          'revision': revision + 1,
          'updatedAt': FieldValue.serverTimestamp(),
          'clientUpdatedAt': Timestamp.fromDate(now),
        });
      } else {
        if (expectedRevision != null)
          throw StateError('This routine no longer exists.');
        transaction.set(ref, {
          'schemaVersion': 1,
          'createdAt': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
          'clientUpdatedAt': Timestamp.fromDate(now),
          'revision': 0,
          'payload': {'name': name.trim(), 'exerciseIds': exerciseIds},
        });
      }
    });
    return RoutineRecord(
      id: ref.id,
      name: name.trim(),
      exerciseIds: exerciseIds,
      revision: (expectedRevision ?? -1) + 1,
      pending: false,
    );
  }

  @override
  Future<void> delete(String uid, String id) => _routines(uid).doc(id).delete();
}
