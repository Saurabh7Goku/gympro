class TrainingPlanValidator {
  static List<String> validate({
    required Map<String, dynamic> plan,
    required int durationWeeks,
    required int sessionMinutes,
    required Set<int> availableWeekdays,
    required Map<String, Map<String, dynamic>> permittedExercises,
  }) {
    final errors = <String>[];
    if (plan['schemaVersion'] != 1) errors.add('schemaVersion must be 1.');
    if ((plan['name'] as String? ?? '').trim().isEmpty)
      errors.add('name is required.');
    if ((plan['durationWeeks'] as num?)?.toInt() != durationWeeks)
      errors.add('durationWeeks must match the request.');
    final weeks = plan['weeks'];
    if (weeks is! List || weeks.length != durationWeeks)
      return [...errors, 'weeks must contain exactly $durationWeeks weeks.'];
    for (var weekOffset = 0; weekOffset < weeks.length; weekOffset++) {
      final week = weeks[weekOffset];
      if (week is! Map) {
        errors.add('week ${weekOffset + 1} is not an object.');
        continue;
      }
      if ((week['weekIndex'] as num?)?.toInt() != weekOffset + 1)
        errors.add('weekIndex values must start at 1 and be sequential.');
      final days = week['days'];
      if (days is! List || days.length != 7) {
        errors.add('week ${weekOffset + 1} must have exactly seven days.');
        continue;
      }
      final seenDays = <int>{};
      for (final day in days) {
        if (day is! Map) {
          errors.add('day must be an object.');
          continue;
        }
        final dayOfWeek = (day['dayOfWeek'] as num?)?.toInt();
        if (dayOfWeek == null ||
            dayOfWeek < 1 ||
            dayOfWeek > 7 ||
            !seenDays.add(dayOfWeek)) {
          errors.add(
            'Every week must contain unique Monday-first days 1 through 7.',
          );
          continue;
        }
        final type = day['type'];
        if (!{'strength', 'cardio', 'rest', 'mixed'}.contains(type))
          errors.add('day type is invalid.');
        final minutes = (day['estimatedMinutes'] as num?)?.toInt();
        if (minutes == null || minutes < 0 || minutes > 240)
          errors.add('day duration must be between 0 and 240 minutes.');
        if (type != 'rest' && !availableWeekdays.contains(dayOfWeek))
          errors.add('Training is scheduled on an unavailable weekday.');
        if (type != 'rest' && minutes != null && minutes > sessionMinutes)
          errors.add('A training day exceeds the session duration limit.');
        final exercises = day['exercises'];
        if (exercises is! List) {
          errors.add('day exercises must be an array.');
          continue;
        }
        for (final exercise in exercises) {
          if (exercise is! Map) {
            errors.add('exercise must be an object.');
            continue;
          }
          final id = exercise['exerciseId'];
          final approved = id is String ? permittedExercises[id] : null;
          if (approved == null) {
            errors.add(
              'Plan references an unknown or unauthorized exercise ID.',
            );
            continue;
          }
          final sets = (exercise['sets'] as num?)?.toInt();
          if (sets == null || sets < 1 || sets > 10)
            errors.add('Exercise sets must be from 1 through 10.');
          final min = (exercise['repMin'] as num?)?.toInt();
          final max = (exercise['repMax'] as num?)?.toInt();
          final duration = (exercise['durationSeconds'] as num?)?.toInt();
          if ((min == null ||
                  max == null ||
                  min < 1 ||
                  max < min ||
                  max > 100) &&
              (duration == null || duration < 1)) {
            errors.add(
              'Exercise needs valid repetitions or a positive duration.',
            );
          }
          final rest = (exercise['restSeconds'] as num?)?.toInt();
          if (rest == null || rest < 0 || rest > 900)
            errors.add('restSeconds must be from 0 through 900.');
          final rpe = (exercise['targetRpe'] as num?)?.toDouble();
          final rir = (exercise['targetRir'] as num?)?.toDouble();
          if (rpe != null && (!rpe.isFinite || rpe < 1 || rpe > 8))
            errors.add('targetRpe is outside the conservative plan limit.');
          if (rir != null && (!rir.isFinite || rir < 0 || rir > 5))
            errors.add('targetRir is outside the allowed range.');
          final load = (exercise['startingLoadKg'] as num?)?.toDouble();
          if (load != null && (!load.isFinite || load < 0 || load > 1000))
            errors.add('startingLoadKg must be a finite non-negative value.');
          final usedEquipment = List<String>.from(
            approved['equipment'] as List? ?? const [],
          );
          final permittedEquipment = List<String>.from(
            approved['permittedEquipment'] as List? ?? const [],
          );
          if (!usedEquipment.every(permittedEquipment.contains))
            errors.add(
              'Exercise equipment does not match the user’s available equipment.',
            );
          for (final key in ['easierAlternativeId', 'harderAlternativeId']) {
            final alternative = exercise[key];
            if (alternative != null &&
                (alternative is! String ||
                    !permittedExercises.containsKey(alternative))) {
              errors.add('Exercise alternative is unknown or unauthorized.');
            }
          }
        }
      }
      if (seenDays.length != 7)
        errors.add('Each week must include all seven unique days.');
    }
    return errors;
  }
}
