import 'package:flutter_test/flutter_test.dart';
import 'package:fitforge_ai/features/workouts/data/workout_repository.dart';
import 'package:fitforge_ai/features/workouts/domain/workout_analytics.dart';

void main() {
  group('WorkoutAnalytics', () {
    test('Epley estimate accepts a working set in the supported rep range', () {
      expect(
        WorkoutAnalytics.epleyOneRepMax(loadKg: 60, reps: 10),
        closeTo(80, 0.001),
      );
    });

    test(
      'excludes warm-ups, bodyweight-only sets, and high rep sets from e1RM',
      () {
        expect(
          WorkoutAnalytics.epleyOneRepMax(
            loadKg: 60,
            reps: 8,
            setType: 'warmup',
          ),
          isNull,
        );
        expect(WorkoutAnalytics.epleyOneRepMax(loadKg: 0, reps: 8), isNull);
        expect(WorkoutAnalytics.epleyOneRepMax(loadKg: 10, reps: 16), isNull);
      },
    );

    test(
      'volume includes logged work while best records use eligible sets only',
      () {
        final workouts = [
          WorkoutEntry(
            id: 'workout-1',
            startedAt: DateTime.utc(2026, 10, 20),
            hasPendingWrites: false,
            payload: {
              'sets': [
                {
                  'exerciseName': 'Bench Press',
                  'loadKg': 60.0,
                  'reps': 10,
                  'setType': 'working',
                },
                {
                  'exerciseName': ' bench   press ',
                  'loadKg': 20.0,
                  'reps': 10,
                  'setType': 'warmup',
                },
                {
                  'exerciseName': 'Push-up',
                  'loadKg': 0.0,
                  'reps': 15,
                  'setType': 'working',
                },
              ],
            },
          ),
        ];
        final records = WorkoutAnalytics.recordsFrom(workouts);
        final bench = records.singleWhere(
          (item) => item.exerciseName == 'Bench Press',
        );
        expect(bench.sessionCount, 1);
        expect(bench.completedSetCount, 2);
        expect(bench.volumeKg, 800);
        expect(bench.bestLoadKg, 60);
        expect(bench.estimatedOneRepMaxKg, closeTo(80, 0.001));
        final pushUp = records.singleWhere(
          (item) => item.exerciseName == 'Push-up',
        );
        expect(pushUp.estimatedOneRepMaxKg, isNull);
      },
    );
  });
}
