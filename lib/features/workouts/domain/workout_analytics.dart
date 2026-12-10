import '../data/workout_repository.dart';

class ExerciseStrengthRecord {
  const ExerciseStrengthRecord({
    required this.exerciseName,
    required this.sessionCount,
    required this.completedSetCount,
    required this.volumeKg,
    required this.bestLoadKg,
    required this.estimatedOneRepMaxKg,
    required this.estimatedOneRepMaxReps,
    required this.lastPerformedAt,
  });

  final String exerciseName;
  final int sessionCount;
  final int completedSetCount;
  final double volumeKg;
  final double? bestLoadKg;
  final double? estimatedOneRepMaxKg;
  final int? estimatedOneRepMaxReps;
  final DateTime? lastPerformedAt;
}

class WorkoutAnalytics {
  const WorkoutAnalytics._();

  /// Epley estimate for a completed working set. It is not suitable for
  /// warm-ups, bodyweight-only movements, or high-repetition endurance sets.
  static double? epleyOneRepMax({
    required double loadKg,
    required int reps,
    String setType = 'working',
  }) {
    if (setType != 'working' ||
        !loadKg.isFinite ||
        loadKg <= 0 ||
        reps < 1 ||
        reps > 15) {
      return null;
    }
    return (loadKg * (1 + reps / 30)).toDouble();
  }

  static double volumeKg(Iterable<Map<String, dynamic>> sets) =>
      sets.fold<double>(
        0,
        (sum, set) =>
            sum +
            (((set['loadKg'] as num?)?.toDouble() ?? 0) *
                    ((set['reps'] as num?)?.toInt() ?? 0))
                .toDouble(),
      );

  static List<ExerciseStrengthRecord> recordsFrom(List<WorkoutEntry> workouts) {
    final records = <String, _MutableRecord>{};
    for (final workout in workouts) {
      final rawSets = workout.payload['sets'] as List? ?? const [];
      final seenInSession = <String>{};
      for (final raw in rawSets.whereType<Map>()) {
        final set = Map<String, dynamic>.from(raw);
        final name = (set['exerciseName'] as String? ?? '').trim();
        final key = name.toLowerCase().replaceAll(RegExp(r'\s+'), ' ');
        if (key.isEmpty) continue;
        final record = records.putIfAbsent(key, () => _MutableRecord(name));
        if (seenInSession.add(key)) record.sessionCount++;
        record.completedSetCount++;

        final load = (set['loadKg'] as num?)?.toDouble() ?? 0;
        final reps = (set['reps'] as num?)?.toInt() ?? 0;
        if (!load.isFinite || load < 0 || reps < 0) continue;
        record.volumeKg += (load * reps).toDouble();
        if (workout.startedAt != null &&
            (record.lastPerformedAt == null ||
                workout.startedAt!.isAfter(record.lastPerformedAt!))) {
          record.lastPerformedAt = workout.startedAt;
        }
        final estimated = epleyOneRepMax(
          loadKg: load,
          reps: reps,
          setType: set['setType'] as String? ?? 'working',
        );
        if (estimated != null) {
          if (record.bestLoadKg == null || load > record.bestLoadKg!) {
            record.bestLoadKg = load;
          }
          if (record.estimatedOneRepMaxKg == null ||
              estimated > record.estimatedOneRepMaxKg!) {
            record.estimatedOneRepMaxKg = estimated;
            record.estimatedOneRepMaxReps = reps;
          }
        }
      }
    }
    return records.values
        .map(
          (record) => ExerciseStrengthRecord(
            exerciseName: record.exerciseName,
            sessionCount: record.sessionCount,
            completedSetCount: record.completedSetCount,
            volumeKg: record.volumeKg,
            bestLoadKg: record.bestLoadKg,
            estimatedOneRepMaxKg: record.estimatedOneRepMaxKg,
            estimatedOneRepMaxReps: record.estimatedOneRepMaxReps,
            lastPerformedAt: record.lastPerformedAt,
          ),
        )
        .toList(growable: false)
      ..sort(
        (left, right) => (right.estimatedOneRepMaxKg ?? 0).compareTo(
          left.estimatedOneRepMaxKg ?? 0,
        ),
      );
  }
}

class _MutableRecord {
  _MutableRecord(this.exerciseName);
  final String exerciseName;
  int sessionCount = 0;
  int completedSetCount = 0;
  double volumeKg = 0;
  double? bestLoadKg;
  double? estimatedOneRepMaxKg;
  int? estimatedOneRepMaxReps;
  DateTime? lastPerformedAt;
}
