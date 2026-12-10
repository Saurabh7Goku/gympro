import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:uuid/uuid.dart';
import 'package:timezone/timezone.dart' as timezone;

class WorkoutEntry {
  const WorkoutEntry({
    required this.id,
    required this.startedAt,
    required this.payload,
    required this.hasPendingWrites,
  });
  final String id;
  final DateTime? startedAt;
  final Map<String, dynamic> payload;
  final bool hasPendingWrites;
}

abstract interface class WorkoutRepository {
  Stream<List<WorkoutEntry>> watchRecent(String uid);
  Stream<WorkoutEntry?> watchActive(String uid);
  Future<String> start(
    String uid, {
    String? routineId,
    List<String> exerciseIds = const [],
    String? planId,
    int? planVersion,
    Map<String, dynamic>? planSnapshot,
    List<Map<String, dynamic>> plannedExercises = const [],
  });
  Future<void> addSet(
    String uid,
    String sessionId, {
    required String exerciseName,
    required int reps,
    required double loadKg,
    String setType = 'working',
    double? rpe,
    String? notes,
    int restSeconds = 90,
  });
  Future<void> editSet(
    String uid,
    String sessionId,
    Map<String, dynamic> oldSet, {
    required String exerciseName,
    required int reps,
    required double loadKg,
    required String setType,
    double? rpe,
    String? notes,
  });
  Future<void> removeSet(
    String uid,
    String sessionId,
    Map<String, dynamic> set,
  );
  Future<void> pause(String uid, String sessionId);
  Future<void> resume(
    String uid,
    String sessionId, {
    required int pausedSeconds,
  });
  Future<void> setRestTimerDeadline(
    String uid,
    String sessionId,
    DateTime deadline,
  );
  Future<void> finish(String uid, String sessionId, {String? note});
  Future<void> discard(String uid, String sessionId);
  Future<void> deleteWorkout(String uid, String workoutId);
}

class FirestoreWorkoutRepository implements WorkoutRepository {
  FirestoreWorkoutRepository(this._firestore);
  final FirebaseFirestore _firestore;
  static const _uuid = Uuid();
  CollectionReference<Map<String, dynamic>> _collection(
    String uid,
    String name,
  ) => _firestore.collection('users').doc(uid).collection(name);

  WorkoutEntry _entry(QueryDocumentSnapshot<Map<String, dynamic>> doc) {
    return _entryFromData(doc.id, doc.data(), doc.metadata.hasPendingWrites);
  }

  WorkoutEntry _entryFromData(
    String id,
    Map<String, dynamic> raw,
    bool hasPendingWrites,
  ) {
    final payload = Map<String, dynamic>.from(
      raw['payload'] as Map? ?? const {},
    );
    final createdAt = payload['startedAt'];
    return WorkoutEntry(
      id: id,
      startedAt: createdAt is String ? DateTime.tryParse(createdAt) : null,
      payload: payload,
      hasPendingWrites: hasPendingWrites,
    );
  }

  @override
  Stream<List<WorkoutEntry>> watchRecent(String uid) =>
      _collection(uid, 'workouts')
          .orderBy('createdAt', descending: true)
          .limit(100)
          .snapshots(includeMetadataChanges: true)
          .map((snapshot) => snapshot.docs.map(_entry).toList(growable: false));

  @override
  Stream<WorkoutEntry?> watchActive(String uid) =>
      _collection(
        uid,
        'activeSessions',
      ).doc('current').snapshots(includeMetadataChanges: true).map((snapshot) {
        if (!snapshot.exists) return null;
        final entry = _entryFromData(
          snapshot.id,
          snapshot.data()!,
          snapshot.metadata.hasPendingWrites,
        );
        final sessionId = entry.payload['sessionId'] as String?;
        return WorkoutEntry(
          id: sessionId ?? snapshot.id,
          startedAt: entry.startedAt,
          payload: entry.payload,
          hasPendingWrites: entry.hasPendingWrites,
        );
      });

  @override
  Future<String> start(
    String uid, {
    String? routineId,
    List<String> exerciseIds = const [],
    String? planId,
    int? planVersion,
    Map<String, dynamic>? planSnapshot,
    List<Map<String, dynamic>> plannedExercises = const [],
  }) async {
    final activeRef = _collection(uid, 'activeSessions').doc('current');
    final id = _uuid.v4();
    final localStart = DateTime.now();
    final payload = <String, dynamic>{
      'startedAt': localStart.toUtc().toIso8601String(),
      'sessionId': id,
      'localDate':
          '${localStart.year.toString().padLeft(4, '0')}-${localStart.month.toString().padLeft(2, '0')}-${localStart.day.toString().padLeft(2, '0')}',
      'timezone': timezone.local.name,
      'timezoneOffsetMinutes': localStart.timeZoneOffset.inMinutes,
      'mode': planId != null
          ? 'planned'
          : routineId != null
          ? 'routine'
          : 'freestyle',
      if (routineId != null) 'routineId': routineId,
      if (planId != null) 'planId': planId,
      if (planVersion != null) 'planVersion': planVersion,
      if (planSnapshot != null) 'planSnapshot': planSnapshot,
      if (exerciseIds.isNotEmpty) 'plannedExerciseIds': exerciseIds,
      if (plannedExercises.isNotEmpty) 'plannedExercises': plannedExercises,
      'sets': <Map<String, dynamic>>[],
    };
    return _firestore.runTransaction<String>((transaction) async {
      final existing = await transaction.get(activeRef);
      if (existing.exists)
        return (existing.data()?['payload'] as Map?)?['sessionId'] as String? ??
            activeRef.id;
      transaction.set(activeRef, {
        'schemaVersion': 1,
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
        'clientUpdatedAt': Timestamp.fromDate(localStart.toUtc()),
        'revision': 0,
        'payload': payload,
      });
      return id;
    });
  }

  @override
  Future<void> addSet(
    String uid,
    String sessionId, {
    required String exerciseName,
    required int reps,
    required double loadKg,
    String setType = 'working',
    double? rpe,
    String? notes,
    int restSeconds = 90,
  }) async {
    if (exerciseName.trim().isEmpty || exerciseName.length > 100)
      throw ArgumentError('Enter an exercise name of 1–100 characters.');
    if (reps < 1 ||
        reps > 100 ||
        !loadKg.isFinite ||
        loadKg < 0 ||
        loadKg > 1000)
      throw ArgumentError('Enter valid reps and load.');
    if (!const {'warmup', 'working', 'drop', 'failure'}.contains(setType))
      throw ArgumentError('Choose a valid set type.');
    if (rpe != null && (!rpe.isFinite || rpe < 1 || rpe > 10))
      throw ArgumentError('RPE must be between 1 and 10.');
    if (restSeconds < 0 || restSeconds > 900)
      throw ArgumentError('Rest time must be between 0 and 15 minutes.');
    if ((notes?.length ?? 0) > 500)
      throw ArgumentError('Set notes must be 500 characters or fewer.');
    final now = DateTime.now().toUtc();
    final set = <String, dynamic>{
      'id': _uuid.v4(),
      'exerciseName': exerciseName.trim(),
      'reps': reps,
      'loadKg': loadKg,
      'setType': setType,
      if (rpe != null) 'rpe': rpe,
      if (notes?.trim().isNotEmpty == true) 'notes': notes!.trim(),
      'completedAt': now.toIso8601String(),
    };
    final update = <String, dynamic>{
      'payload.sets': FieldValue.arrayUnion([set]),
      'clientUpdatedAt': Timestamp.fromDate(now),
      'updatedAt': FieldValue.serverTimestamp(),
      'revision': FieldValue.increment(1),
    };
    if (restSeconds > 0)
      update['payload.restTimerDeadline'] = now
          .add(Duration(seconds: restSeconds))
          .toIso8601String();
    await _collection(uid, 'activeSessions').doc('current').update(update);
  }

  @override
  Future<void> editSet(
    String uid,
    String sessionId,
    Map<String, dynamic> oldSet, {
    required String exerciseName,
    required int reps,
    required double loadKg,
    required String setType,
    double? rpe,
    String? notes,
  }) async {
    _validateSet(
      exerciseName: exerciseName,
      reps: reps,
      loadKg: loadKg,
      setType: setType,
      rpe: rpe,
      notes: notes,
    );
    final id = oldSet['id'];
    if (id is! String || id.isEmpty)
      throw StateError(
        'This set cannot be edited because it has no stable ID.',
      );
    final updatedSet = <String, dynamic>{
      'id': id,
      'exerciseName': exerciseName.trim(),
      'reps': reps,
      'loadKg': loadKg,
      'setType': setType,
      if (rpe != null) 'rpe': rpe,
      if (notes?.trim().isNotEmpty == true) 'notes': notes!.trim(),
      if (oldSet['completedAt'] != null) 'completedAt': oldSet['completedAt'],
    };
    final activeRef = _collection(uid, 'activeSessions').doc('current');
    await _firestore.runTransaction((transaction) async {
      final snapshot = await transaction.get(activeRef);
      if (!snapshot.exists)
        throw StateError('This active session no longer exists.');
      final raw = snapshot.data()!;
      final payload = Map<String, dynamic>.from(
        raw['payload'] as Map? ?? const {},
      );
      if (payload['sessionId'] != sessionId)
        throw StateError(
          'A different session is active. Reload before editing this set.',
        );
      final sets = List<Map<String, dynamic>>.from(
        (payload['sets'] as List? ?? const []).whereType<Map>().map(
          (item) => Map<String, dynamic>.from(item),
        ),
      );
      final index = sets.indexWhere((set) => set['id'] == id);
      if (index < 0)
        throw StateError(
          'This set changed. Reload the active session before editing it.',
        );
      sets[index] = updatedSet;
      final now = DateTime.now().toUtc();
      transaction.update(activeRef, {
        'payload.sets': sets,
        'clientUpdatedAt': Timestamp.fromDate(now),
        'updatedAt': FieldValue.serverTimestamp(),
        'revision': ((raw['revision'] as num?)?.toInt() ?? 0) + 1,
      });
    });
  }

  @override
  Future<void> removeSet(
    String uid,
    String sessionId,
    Map<String, dynamic> set,
  ) async {
    final id = set['id'];
    if (id is! String || id.isEmpty)
      throw StateError(
        'This set cannot be removed because it has no stable ID.',
      );
    final activeRef = _collection(uid, 'activeSessions').doc('current');
    await _firestore.runTransaction((transaction) async {
      final snapshot = await transaction.get(activeRef);
      if (!snapshot.exists)
        throw StateError('This active session no longer exists.');
      final raw = snapshot.data()!;
      final payload = Map<String, dynamic>.from(
        raw['payload'] as Map? ?? const {},
      );
      if (payload['sessionId'] != sessionId)
        throw StateError(
          'A different session is active. Reload before removing this set.',
        );
      final sets = List<Map<String, dynamic>>.from(
        (payload['sets'] as List? ?? const []).whereType<Map>().map(
          (item) => Map<String, dynamic>.from(item),
        ),
      );
      final index = sets.indexWhere((entry) => entry['id'] == id);
      if (index < 0)
        throw StateError(
          'This set changed. Reload the active session before removing it.',
        );
      sets.removeAt(index);
      final now = DateTime.now().toUtc();
      transaction.update(activeRef, {
        'payload.sets': sets,
        'clientUpdatedAt': Timestamp.fromDate(now),
        'updatedAt': FieldValue.serverTimestamp(),
        'revision': ((raw['revision'] as num?)?.toInt() ?? 0) + 1,
      });
    });
  }

  void _validateSet({
    required String exerciseName,
    required int reps,
    required double loadKg,
    required String setType,
    double? rpe,
    String? notes,
  }) {
    if (exerciseName.trim().isEmpty || exerciseName.length > 100)
      throw ArgumentError('Enter an exercise name of 1–100 characters.');
    if (reps < 1 ||
        reps > 100 ||
        !loadKg.isFinite ||
        loadKg < 0 ||
        loadKg > 1000)
      throw ArgumentError('Enter valid reps and load.');
    if (!const {'warmup', 'working', 'drop', 'failure'}.contains(setType))
      throw ArgumentError('Choose a valid set type.');
    if (rpe != null && (!rpe.isFinite || rpe < 1 || rpe > 10))
      throw ArgumentError('RPE must be between 1 and 10.');
    if ((notes?.length ?? 0) > 500)
      throw ArgumentError('Set notes must be 500 characters or fewer.');
  }

  @override
  Future<void> pause(String uid, String sessionId) async {
    final now = DateTime.now().toUtc();
    await _collection(uid, 'activeSessions').doc('current').update({
      'payload.pausedAt': now.toIso8601String(),
      'clientUpdatedAt': Timestamp.fromDate(now),
      'updatedAt': FieldValue.serverTimestamp(),
      'revision': FieldValue.increment(1),
    });
  }

  @override
  Future<void> resume(
    String uid,
    String sessionId, {
    required int pausedSeconds,
  }) async {
    final now = DateTime.now().toUtc();
    await _collection(uid, 'activeSessions').doc('current').update({
      'payload.pausedAt': FieldValue.delete(),
      'payload.pausedSeconds': FieldValue.increment(
        pausedSeconds.clamp(0, 86400),
      ),
      'clientUpdatedAt': Timestamp.fromDate(now),
      'updatedAt': FieldValue.serverTimestamp(),
      'revision': FieldValue.increment(1),
    });
  }

  @override
  Future<void> setRestTimerDeadline(
    String uid,
    String sessionId,
    DateTime deadline,
  ) async {
    final now = DateTime.now().toUtc();
    await _collection(uid, 'activeSessions').doc('current').update({
      'payload.restTimerDeadline': deadline.toUtc().toIso8601String(),
      'clientUpdatedAt': Timestamp.fromDate(now),
      'updatedAt': FieldValue.serverTimestamp(),
      'revision': FieldValue.increment(1),
    });
  }

  @override
  Future<void> finish(String uid, String sessionId, {String? note}) async {
    final activeRef = _collection(uid, 'activeSessions').doc('current');
    final current = await activeRef.get();
    if (!current.exists) {
      if ((await _collection(uid, 'workouts').doc(sessionId).get()).exists)
        return;
      throw StateError('This active session no longer exists.');
    }
    final old = current.data()!;
    final payload = Map<String, dynamic>.from(
      old['payload'] as Map? ?? const {},
    );
    if (payload['sessionId'] != sessionId)
      throw StateError(
        'A different session is active. Reload before finishing.',
      );
    final now = DateTime.now().toUtc();
    payload['finishedAt'] = now.toIso8601String();
    payload['note'] = note?.trim();
    final started =
        DateTime.tryParse(payload['startedAt'] as String? ?? '') ?? now;
    final pausedAt = DateTime.tryParse(payload['pausedAt'] as String? ?? '');
    final pausedSeconds = (payload['pausedSeconds'] as num?)?.toInt() ?? 0;
    final currentPauseSeconds = pausedAt == null
        ? 0
        : now.difference(pausedAt).inSeconds;
    payload['durationSeconds'] =
        (now.difference(started).inSeconds -
                pausedSeconds -
                currentPauseSeconds)
            .clamp(0, 86400);
    payload['sessionId'] = sessionId;
    final batch = _firestore.batch();
    batch.set(_collection(uid, 'workouts').doc(sessionId), {
      'schemaVersion': 1,
      'createdAt': old['createdAt'] ?? FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
      'clientUpdatedAt': Timestamp.fromDate(now),
      'revision': (old['revision'] as int? ?? 0) + 1,
      'payload': payload,
    });
    batch.delete(activeRef);
    await batch.commit();
  }

  @override
  Future<void> discard(String uid, String sessionId) async {
    final activeRef = _collection(uid, 'activeSessions').doc('current');
    final active = await activeRef.get();
    if (!active.exists) return;
    if ((active.data()?['payload'] as Map?)?['sessionId'] != sessionId)
      throw StateError(
        'A different session is active. Reload before discarding.',
      );
    await activeRef.delete();
  }

  @override
  Future<void> deleteWorkout(String uid, String workoutId) =>
      _collection(uid, 'workouts').doc(workoutId).delete();
}
