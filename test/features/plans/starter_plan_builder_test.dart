import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:fitforge_ai/core/errors/app_failure.dart';
import 'package:fitforge_ai/features/plans/domain/equipment_access.dart';
import 'package:fitforge_ai/features/plans/domain/starter_plan_builder.dart';
import 'package:fitforge_ai/features/plans/domain/training_plan_validator.dart';

import '../../fixtures/training_profile.dart';

void main() {
  final references = List<Map<String, dynamic>>.from(
    (jsonDecode(File('assets/exercises/catalogue.v1.json').readAsStringSync())
            as Map)['exercises']
        as List,
  );

  test('full gym expands to equipment; dumbbells do not imply a bench', () {
    expect(EquipmentAccess.permits(['full_gym'], ['barbell', 'bench']), isTrue);
    expect(EquipmentAccess.permits(['home_dumbbells'], ['dumbbell']), isTrue);
    expect(EquipmentAccess.permits(['home_dumbbells'], ['bench']), isFalse);
    expect(EquipmentAccess.permits(['bodyweight'], ['cable']), isFalse);
  });

  for (final equipment in [
    ['bodyweight'],
    ['home_dumbbells'],
    ['full_gym'],
    ['bands'],
  ]) {
    test('template works with $equipment without AI consent or animations', () {
      final allowed = references
          .where(
            (exercise) => EquipmentAccess.permits(
              equipment,
              List<String>.from(exercise['equipment'] as List),
            ),
          )
          .map(
            (exercise) => {
              ...exercise,
              'permittedEquipment': exercise['equipment'],
            },
          )
          .toList();
      final input = profile.copyWith(
        equipment: equipment,
        aiProcessingConsent: false,
        sessionMinutes: 30,
      );
      final result = StarterPlanBuilder.build(
        profile: input,
        catalogue: allowed,
        durationWeeks: 4,
        today: DateTime(2026, 10, 20),
      );
      expect(result['startLocalDate'], '2026-10-26');
      expect(result['generationMethod'], 'local_template');
      expect(
        TrainingPlanValidator.validate(
          plan: result,
          durationWeeks: 4,
          sessionMinutes: 30,
          availableWeekdays: {1, 3, 5},
          permittedExercises: {
            for (final exercise in allowed) exercise['id'] as String: exercise,
          },
        ),
        isEmpty,
      );
      final weeks = result['weeks'] as List;
      expect(weeks.last['isDeload'], isTrue);
      for (final week in weeks) {
        expect(
          (week['days'] as List).where((day) => day['type'] != 'rest').length,
          3,
        );
        for (final day in week['days']) {
          expect(day['estimatedMinutes'], lessThanOrEqualTo(30));
          if (![1, 3, 5].contains(day['dayOfWeek']))
            expect(day['exercises'], isEmpty);
        }
      }
    });
  }

  test('six training days use alternating upper/lower sessions', () {
    final allowed = references
        .map(
          (exercise) => {
            ...exercise,
            'permittedEquipment': exercise['equipment'],
          },
        )
        .toList();
    final result = StarterPlanBuilder.build(
      profile: profile.copyWith(
        trainingDays: 6,
        preferredWeekdays: [1, 2, 3, 4, 5, 6],
      ),
      catalogue: allowed,
      durationWeeks: 6,
    );
    final days = ((result['weeks'] as List).first['days'] as List);
    expect(days[0]['focus'], 'Upper body & core');
    expect(days[1]['focus'], 'Lower body & core');
    expect(days[6]['type'], 'rest');
  });

  test('readiness and incomplete schedules cannot create a template', () {
    expect(
      () => StarterPlanBuilder.build(
        profile: profile.copyWith(readinessFlag: true),
        catalogue: references,
        durationWeeks: 4,
      ),
      throwsA(isA<PermissionFailure>()),
    );
    expect(
      () => StarterPlanBuilder.build(
        profile: profile.copyWith(preferredWeekdays: [1]),
        catalogue: references,
        durationWeeks: 4,
      ),
      throwsA(isA<ValidationFailure>()),
    );
  });
}
