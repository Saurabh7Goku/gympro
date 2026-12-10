/// Date-based view and edits for a Monday-first plan calendar.
///
/// Accepted plans remain immutable: these helpers return a new override map
/// which the repository stores in a new plan revision.
class TrainingPlanCalendar {
  const TrainingPlanCalendar._();

  static String dateKey(DateTime date) =>
      '${date.year.toString().padLeft(4, '0')}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';

  static DateTime? parseDate(Object? value) {
    if (value is! String || !RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(value))
      return null;
    final parsed = DateTime.tryParse(value);
    if (parsed == null || dateKey(parsed) != value) return null;
    return DateTime.utc(parsed.year, parsed.month, parsed.day);
  }

  static Map<String, Map<String, dynamic>> overridesFrom(
    Map<String, dynamic> plan,
  ) {
    final raw = plan['calendarOverrides'];
    if (raw is! Map) return {};
    return {
      for (final entry in raw.entries)
        if (entry.key is String && entry.value is Map)
          entry.key as String: Map<String, dynamic>.from(entry.value as Map),
    };
  }

  static Map<String, dynamic>? dayFor(
    Map<String, dynamic> plan,
    DateTime date,
  ) {
    final start = parseDate(plan['startLocalDate']);
    final weeks = plan['weeks'];
    final duration = (plan['durationWeeks'] as num?)?.toInt();
    if (start == null || weeks is! List || duration == null || duration < 1)
      return null;
    final localDate = DateTime.utc(date.year, date.month, date.day);
    final offset = localDate.difference(start).inDays;
    if (offset < 0 || offset >= duration * 7) return null;
    final override = overridesFrom(plan)[dateKey(localDate)];
    if (override != null && override['day'] is Map) {
      return Map<String, dynamic>.from(override['day'] as Map);
    }
    final weekIndex = offset ~/ 7;
    if (weekIndex >= weeks.length || weeks[weekIndex] is! Map) return null;
    final days = (weeks[weekIndex] as Map)['days'];
    if (days is! List) return null;
    for (final raw in days) {
      if (raw is Map &&
          (raw['dayOfWeek'] as num?)?.toInt() == localDate.weekday) {
        return Map<String, dynamic>.from(raw);
      }
    }
    return null;
  }

  static Map<String, Map<String, dynamic>> skip({
    required Map<String, dynamic> plan,
    required Map<String, Map<String, dynamic>> current,
    required DateTime date,
    required DateTime today,
  }) {
    _requireFutureDate(plan, date, today);
    final day = dayFor({...plan, 'calendarOverrides': current}, date);
    if (day == null || day['type'] == 'rest')
      throw StateError('Choose a scheduled training day to skip.');
    final next = Map<String, Map<String, dynamic>>.from(current);
    next[dateKey(date)] = {
      'action': 'skip',
      'day': {
        ...day,
        'type': 'rest',
        'focus': 'Skipped · ${day['focus'] ?? 'training day'}',
        'estimatedMinutes': 0,
        'exercises': <dynamic>[],
        'cardioBlocks': <dynamic>[],
        'warmup': <dynamic>[],
        'cooldown': <dynamic>[],
      },
    };
    return next;
  }

  static Map<String, Map<String, dynamic>> move({
    required Map<String, dynamic> plan,
    required Map<String, Map<String, dynamic>> current,
    required DateTime from,
    required DateTime to,
    required DateTime today,
    bool swap = false,
  }) {
    _requireFutureDate(plan, from, today);
    _requireFutureDate(plan, to, today);
    if (dateKey(from) == dateKey(to))
      throw StateError('Choose a different destination date.');
    final sourceDay = dayFor({...plan, 'calendarOverrides': current}, from);
    final targetDay = dayFor({...plan, 'calendarOverrides': current}, to);
    if (sourceDay == null || sourceDay['type'] == 'rest')
      throw StateError('Choose a scheduled training day to move.');
    if (targetDay == null)
      throw StateError('The destination must be inside this plan.');
    if (targetDay['type'] != 'rest' && !swap)
      throw StateError('Choose a rest day or select swap.');

    final next = Map<String, Map<String, dynamic>>.from(current);
    if (targetDay['type'] == 'rest') {
      next[dateKey(from)] = {
        'action': 'move-source',
        'day': _restFor(sourceDay, from.weekday),
      };
      next[dateKey(to)] = {
        'action': 'move-destination',
        'day': {...sourceDay, 'dayOfWeek': to.weekday},
      };
    } else {
      next[dateKey(from)] = {
        'action': 'swap',
        'day': {...targetDay, 'dayOfWeek': from.weekday},
      };
      next[dateKey(to)] = {
        'action': 'swap',
        'day': {...sourceDay, 'dayOfWeek': to.weekday},
      };
    }
    return next;
  }

  static Map<String, dynamic> _restFor(
    Map<String, dynamic> source,
    int weekday,
  ) => {
    ...source,
    'dayOfWeek': weekday,
    'type': 'rest',
    'focus': 'Rest · moved to another day',
    'estimatedMinutes': 0,
    'exercises': <dynamic>[],
    'cardioBlocks': <dynamic>[],
    'warmup': <dynamic>[],
    'cooldown': <dynamic>[],
  };

  static void _requireFutureDate(
    Map<String, dynamic> plan,
    DateTime date,
    DateTime today,
  ) {
    final start = parseDate(plan['startLocalDate']);
    final weeks = (plan['durationWeeks'] as num?)?.toInt() ?? 0;
    final value = DateTime.utc(date.year, date.month, date.day);
    final current = DateTime.utc(today.year, today.month, today.day);
    if (start == null ||
        value.isBefore(current) ||
        value.isBefore(start) ||
        value.difference(start).inDays >= weeks * 7) {
      throw StateError('Choose a future date inside the active plan.');
    }
  }
}
