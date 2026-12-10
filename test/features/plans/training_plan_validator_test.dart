import 'package:flutter_test/flutter_test.dart';
import 'package:fitforge_ai/features/plans/domain/training_plan_validator.dart';

Map<String, dynamic> _restPlan() => <String, dynamic>{
  'schemaVersion': 1,
  'name': 'Validated rest plan',
  'durationWeeks': 4,
  'weeks': <dynamic>[
    for (var week = 1; week <= 4; week++)
      <String, dynamic>{
        'weekIndex': week,
        'days': <dynamic>[
          for (var day = 1; day <= 7; day++)
            <String, dynamic>{
              'dayOfWeek': day,
              'type': 'rest',
              'estimatedMinutes': 0,
              'exercises': <Map<String, dynamic>>[],
            },
        ],
      },
  ],
};

void main() {
  group('TrainingPlanValidator', () {
    test('accepts a complete seven-day plan skeleton', () {
      final errors = TrainingPlanValidator.validate(
        plan: _restPlan(),
        durationWeeks: 4,
        sessionMinutes: 60,
        availableWeekdays: {1, 3, 5},
        permittedExercises: const {},
      );
      expect(errors, isEmpty);
    });

    test('rejects duplicate weekdays', () {
      final plan = _restPlan();
      final firstWeek = Map<String, dynamic>.from(
        (plan['weeks'] as List).first as Map,
      );
      final days = List<Map<String, dynamic>>.from(
        (firstWeek['days'] as List).map(
          (day) => Map<String, dynamic>.from(day as Map),
        ),
      );
      days[1]['dayOfWeek'] = 1;
      firstWeek['days'] = days;
      (plan['weeks'] as List)[0] = firstWeek;
      final errors = TrainingPlanValidator.validate(
        plan: plan,
        durationWeeks: 4,
        sessionMinutes: 60,
        availableWeekdays: {1, 3, 5},
        permittedExercises: const {},
      );
      expect(errors, contains(contains('unique Monday-first days')));
    });

    test('rejects an exercise ID outside the permitted catalogue', () {
      final plan = _restPlan();
      final firstWeek = Map<String, dynamic>.from(
        (plan['weeks'] as List).first as Map,
      );
      final days = List<Map<String, dynamic>>.from(
        (firstWeek['days'] as List).map(
          (day) => Map<String, dynamic>.from(day as Map),
        ),
      );
      days[0] = <String, dynamic>{
        ...days[0],
        'type': 'strength',
        'estimatedMinutes': 45,
        'exercises': [
          {
            'exerciseId': 'foreign-exercise',
            'sets': 3,
            'repMin': 8,
            'repMax': 10,
            'restSeconds': 90,
          },
        ],
      };
      firstWeek['days'] = days;
      (plan['weeks'] as List)[0] = firstWeek;
      final errors = TrainingPlanValidator.validate(
        plan: plan,
        durationWeeks: 4,
        sessionMinutes: 60,
        availableWeekdays: {1, 3, 5},
        permittedExercises: const {},
      );
      expect(errors, contains(contains('unknown or unauthorized exercise ID')));
    });
  });
}
