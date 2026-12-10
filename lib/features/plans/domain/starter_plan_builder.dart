import '../../../core/errors/app_failure.dart';
import '../../../core/time/training_date.dart';
import '../../profile/domain/user_profile.dart';

/// A transparent, local template. It does not claim to be AI-generated.
abstract final class StarterPlanBuilder {
  static const _lower = [
    'Dumbbell_Squat',
    'Leg_Press',
    'Bodyweight_Squat',
    'Dumbbell_Lunges',
    'Butt_Lift_Bridge',
  ];
  static const _push = [
    'Dumbbell_Bench_Press',
    'Pushups',
    'Dumbbell_Shoulder_Press',
    'Seated_Dumbbell_Press',
  ];
  static const _pull = [
    'Seated_Cable_Rows',
    'One-Arm_Dumbbell_Row',
    'Band_Pull_Apart',
    'Superman',
  ];
  static const _core = ['Dead_Bug', 'Plank', 'Butt_Lift_Bridge'];

  static Map<String, dynamic> build({
    required UserProfile profile,
    required List<Map<String, dynamic>> catalogue,
    required int durationWeeks,
    DateTime? today,
  }) {
    if (profile.readinessFlag || !profile.readinessAcknowledged) {
      throw const PermissionFailure(
        'Complete the readiness check before creating a training plan.',
      );
    }
    if (![4, 6, 8, 12].contains(durationWeeks)) {
      throw const ValidationFailure('Choose a 4, 6, 8 or 12 week program.');
    }
    final availableDays = profile.preferredWeekdays.toSet();
    if (availableDays.length != profile.trainingDays ||
        availableDays.any((day) => day < 1 || day > 7)) {
      throw const ValidationFailure(
        'Choose your preferred training days in your profile first.',
      );
    }
    final byId = {
      for (final exercise in catalogue) exercise['id'] as String: exercise,
    };
    List<Map<String, dynamic>> group(List<String> ids) => [
      for (final id in ids)
        if (byId[id] != null) byId[id]!,
    ];
    final lower = group(_lower),
        push = group(_push),
        pull = group(_pull),
        core = group(_core);
    if ([lower, push, pull, core].any((items) => items.isEmpty)) {
      throw const ConfigurationFailure(
        'There aren’t enough suitable exercises for this setup. Add bodyweight to your equipment and try again.',
      );
    }
    final date = today ?? TrainingDate.todayIn(profile.timezoneId);
    final start = DateTime(
      date.year,
      date.month,
      date.day,
    ).add(Duration(days: (8 - date.weekday) % 7));
    final dateText =
        '${start.year.toString().padLeft(4, '0')}-${start.month.toString().padLeft(2, '0')}-${start.day.toString().padLeft(2, '0')}';
    final upperLower = profile.trainingDays >= 4;
    return {
      'schemaVersion': 1,
      'name': upperLower ? 'Upper / Lower Foundation' : 'Full Body Foundation',
      'split': upperLower ? 'upper_lower' : 'full_body',
      'rationale': 'A template built from your selected days, equipment and session length. Review each exercise before accepting.',
      'generationMethod': 'local_template',
      'durationWeeks': durationWeeks,
      'startLocalDate': dateText,
      'timezoneId': profile.timezoneId,
      'catalogueVersion': 'reference-2026-10-20',
      'weeks': [
        for (var week = 1; week <= durationWeeks; week++)
          _week(
            week: week,
            profile: profile,
            days: availableDays,
            lower: lower,
            push: push,
            pull: pull,
            core: core,
            upperLower: upperLower,
          ),
      ],
      'weeklyVolumeSummary':
          '${profile.trainingDays} scheduled sessions with warm-up and cooldown time included.',
      'progressionNotes': 'Start with a comfortable load and leave about 3 repetitions in reserve. Add repetitions within the range before increasing weight. Every fourth week reduces the number of sets.',
      'assumptions': [
        'This is a local training template, not an AI-generated or clinician-prescribed program.',
        'Starting loads are unset. Choose a comfortable load for each movement.',
      ],
      'warnings': [
        'Stop any movement that causes pain. Exercise instructions are reference material, not individualized technique clearance.',
      ],
    };
  }

  static Map<String, dynamic> _week({
    required int week,
    required UserProfile profile,
    required Set<int> days,
    required List<Map<String, dynamic>> lower,
    required List<Map<String, dynamic>> push,
    required List<Map<String, dynamic>> pull,
    required List<Map<String, dynamic>> core,
    required bool upperLower,
  }) {
    var session = 0;
    final deload = week % 4 == 0;
    final sets = deload || profile.experience == 'beginner' ? 2 : 3;
    final result = <Map<String, dynamic>>[];
    for (var day = 1; day <= 7; day++) {
      if (!days.contains(day)) {
        result.add({
          'dayOfWeek': day,
          'type': 'rest',
          'focus': 'Recovery',
          'estimatedMinutes': 0,
          'rationale': 'A scheduled rest day.',
          'exercises': [],
          'warmup': [],
          'cooldown': [],
          'recoverySuggestions': ['Rest and recover.'],
        });
        continue;
      }
      final index = session++;
      final isLower = upperLower && index.isOdd;
      Map<String, dynamic> pick(List<Map<String, dynamic>> pool, int offset) =>
          pool[offset % pool.length];
      final selected = upperLower
          ? (isLower
                ? [pick(lower, 0), pick(lower, 1), pick(core, index)]
                : [
                    pick(push, 0),
                    pick(pull, 0),
                    pick(push, 1),
                    pick(core, index),
                  ])
          : [
              pick(lower, index),
              pick(push, index),
              pick(pull, index),
              pick(core, index),
            ];
      final unique = {
        for (final exercise in selected) exercise['id'] as String: exercise,
      };
      final countLimit = ((profile.sessionMinutes - 8) / (sets * 2.0))
          .floor()
          .clamp(2, 5);
      final exercises = unique.values.take(countLimit).toList();
      final minutes = (8 + exercises.length * sets * 2).clamp(
        0,
        profile.sessionMinutes,
      );
      result.add({
        'dayOfWeek': day,
        'type': 'strength',
        'focus': upperLower
            ? (isLower ? 'Lower body & core' : 'Upper body & core')
            : 'Full body ${index.isEven ? 'A' : 'B'}',
        'estimatedMinutes': minutes,
        'rationale': deload
            ? 'A lighter week with fewer sets.'
            : 'Controlled repetitions with comfortable effort.',
        'warmup': [
          {
            'name': 'Easy movement and unloaded practice',
            'durationSeconds': 300,
          },
        ],
        'cooldown': [
          {
            'name': 'Easy movement and relaxed breathing',
            'durationSeconds': 180,
          },
        ],
        'exercises': [
          for (final exercise in exercises)
            {
              'exerciseId': exercise['id'],
              'exerciseName': exercise['name'],
              'sets': sets,
            if (['time', 'duration'].contains(exercise['trackingType']))
                'durationSeconds': 20
              else ...{
                'repMin': profile.goal == 'strength' ? 6 : 8,
                'repMax': profile.goal == 'strength' ? 8 : 12,
              },
              'restSeconds': 90,
              'targetRpe': 6,
              'targetRir': 3,
              'notes': 'Use a comfortable range of motion. Leave repetitions in reserve.',
              'instructionSnapshot': exercise['instructions'],
              'equipmentSnapshot': exercise['equipment'],
            },
        ],
        'recoverySuggestions': [
          'Allow time to recover before your next session.',
        ],
      });
    }
    return {
      'weekIndex': week,
      'phaseName': deload ? 'Recovery week' : 'Foundation',
      'isDeload': deload,
      'progressionNotes': deload
          ? 'Reduce effort this week.'
          : 'Build repetitions before adding load.',
      'days': result,
    };
  }
}
