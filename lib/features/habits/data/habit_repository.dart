import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:timezone/timezone.dart' as timezone;
import 'package:uuid/uuid.dart';

class HabitGoal {
  const HabitGoal({required this.id, required this.name, required this.active});
  final String id;
  final String name;
  final bool active;

  factory HabitGoal.fromDoc(QueryDocumentSnapshot<Map<String, dynamic>> doc) {
    final payload = doc.data()['payload'] as Map? ?? const {};
    return HabitGoal(
      id: doc.id,
      name: payload['name'] as String? ?? 'Habit',
      active: payload['active'] as bool? ?? true,
    );
  }
}

class HabitCheckIn {
  const HabitCheckIn({
    required this.id,
    required this.habitId,
    required this.localDate,
  });
  final String id;
  final String habitId;
  final String localDate;

  factory HabitCheckIn.fromDoc(
    QueryDocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final payload = doc.data()['payload'] as Map? ?? const {};
    return HabitCheckIn(
      id: doc.id,
      habitId: payload['habitId'] as String? ?? '',
      localDate: payload['localDate'] as String? ?? '',
    );
  }
}

class HabitRepository {
  HabitRepository(this._firestore);
  final FirebaseFirestore _firestore;
  static const _uuid = Uuid();

  CollectionReference<Map<String, dynamic>> _collection(
    String uid,
    String name,
  ) => _firestore.collection('users').doc(uid).collection(name);

  Stream<List<HabitGoal>> watchGoals(String uid) => _collection(uid, 'habits')
      .orderBy('createdAt', descending: false)
      .limit(100)
      .snapshots(includeMetadataChanges: true)
      .map(
        (snapshot) => snapshot.docs
            .map(HabitGoal.fromDoc)
            .where((habit) => habit.active)
            .toList(growable: false),
      );

  Stream<List<HabitCheckIn>> watchRecentCheckIns(String uid) =>
      _collection(uid, 'habitLogs')
          .orderBy('createdAt', descending: true)
          .limit(2000)
          .snapshots(includeMetadataChanges: true)
          .map(
            (snapshot) =>
                snapshot.docs.map(HabitCheckIn.fromDoc).toList(growable: false),
          );

  Future<void> addGoal(String uid, String name) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty || trimmed.length > 80)
      throw ArgumentError('Habit name must contain 1–80 characters.');
    final now = DateTime.now();
    final ref = _collection(uid, 'habits').doc(_uuid.v4());
    await ref.set({
      'schemaVersion': 1,
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
      'clientUpdatedAt': Timestamp.fromDate(now.toUtc()),
      'revision': 0,
      'payload': {'name': trimmed, 'active': true},
    });
  }

  Future<void> archiveGoal(String uid, String habitId) async {
    final ref = _collection(uid, 'habits').doc(habitId);
    await _firestore.runTransaction((transaction) async {
      final snapshot = await transaction.get(ref);
      if (!snapshot.exists) return;
      final data = snapshot.data()!;
      final payload = Map<String, dynamic>.from(
        data['payload'] as Map? ?? const {},
      );
      payload['active'] = false;
      final now = DateTime.now().toUtc();
      transaction.set(ref, {
        'schemaVersion': 1,
        'createdAt': data['createdAt'] ?? FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
        'clientUpdatedAt': Timestamp.fromDate(now),
        'revision': (data['revision'] as int? ?? 0) + 1,
        'payload': payload,
      });
    });
  }

  Future<void> setCheckIn(
    String uid, {
    required String habitId,
    required String localDate,
    required bool complete,
  }) async {
    final id = '${habitId}_$localDate';
    final ref = _collection(uid, 'habitLogs').doc(id);
    await _firestore.runTransaction((transaction) async {
      final snapshot = await transaction.get(ref);
      if (complete && !snapshot.exists) {
        final now = DateTime.now().toUtc();
        transaction.set(ref, {
          'schemaVersion': 1,
          'createdAt': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
          'clientUpdatedAt': Timestamp.fromDate(now),
          'revision': 0,
          'localDate': localDate,
          'timezone': timezone.local.name,
          'payload': {'habitId': habitId, 'localDate': localDate},
        });
      } else if (!complete && snapshot.exists) {
        transaction.delete(ref);
      }
    });
  }
}
