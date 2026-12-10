import 'package:flutter_test/flutter_test.dart';
import 'package:fitforge_ai/features/plans/domain/training_plan_calendar.dart';

Map<String, dynamic> _plan() => {
  'startLocalDate': '2026-10-19',
  'durationWeeks': 4,
  'weeks': [
    for (var week = 1; week <= 4; week++)
      {
        'weekIndex': week,
        'days': [
          for (var day = 1; day <= 7; day++)
            {
              'dayOfWeek': day,
              'type': day == 1 || day == 3 ? 'strength' : 'rest',
              'focus': day == 1
                  ? 'Push'
                  : day == 3
                  ? 'Pull'
                  : 'Recovery',
              'estimatedMinutes': day == 1 || day == 3 ? 45 : 0,
              'exercises': day == 1 || day == 3
                  ? [
                      {'exerciseId': 'exercise-$day'},
                    ]
                  : <Map<String, dynamic>>[],
            },
        ],
      },
  ],
};

void main() {
  final monday = DateTime(2026, 10, 19);
  final tuesday = DateTime(2026, 10, 20);
  final wednesday = DateTime(2026, 10, 21);
  final today = DateTime(2026, 10, 18);

  group('TrainingPlanCalendar', () {
    test('resolves plan days from the local calendar date', () {
      expect(TrainingPlanCalendar.dayFor(_plan(), monday)?['focus'], 'Push');
      expect(TrainingPlanCalendar.dayFor(_plan(), tuesday)?['type'], 'rest');
      expect(
        TrainingPlanCalendar.dayFor(_plan(), DateTime(2026, 11, 16)),
        isNull,
      );
    });

    test(
      'skip creates an override and leaves the accepted source unchanged',
      () {
        final plan = _plan();
        final updated = TrainingPlanCalendar.skip(
          plan: plan,
          current: const {},
          date: monday,
          today: today,
        );

        expect(
          TrainingPlanCalendar.dayFor({
            ...plan,
            'calendarOverrides': updated,
          }, monday)?['type'],
          'rest',
        );
        expect(TrainingPlanCalendar.dayFor(plan, monday)?['type'], 'strength');
      },
    );

    test('move transfers a session to a rest day', () {
      final plan = _plan();
      final updated = TrainingPlanCalendar.move(
        plan: plan,
        current: const {},
        from: monday,
        to: tuesday,
        today: today,
      );

      expect(
        TrainingPlanCalendar.dayFor({
          ...plan,
          'calendarOverrides': updated,
        }, monday)?['type'],
        'rest',
      );
      expect(
        TrainingPlanCalendar.dayFor({
          ...plan,
          'calendarOverrides': updated,
        }, tuesday)?['focus'],
        'Push',
      );
    });

    test('swap exchanges two scheduled sessions', () {
      final plan = _plan();
      final updated = TrainingPlanCalendar.move(
        plan: plan,
        current: const {},
        from: monday,
        to: wednesday,
        today: today,
        swap: true,
      );

      final revisedPlan = {...plan, 'calendarOverrides': updated};
      expect(
        TrainingPlanCalendar.dayFor(revisedPlan, monday)?['focus'],
        'Pull',
      );
      expect(
        TrainingPlanCalendar.dayFor(revisedPlan, wednesday)?['focus'],
        'Push',
      );
    });

    test('rejects moving a session onto another training day without swap', () {
      expect(
        () => TrainingPlanCalendar.move(
          plan: _plan(),
          current: const {},
          from: monday,
          to: wednesday,
          today: today,
        ),
        throwsStateError,
      );
    });
  });
}
