import 'package:timezone/timezone.dart' as timezone;

class TrainingDate {
  static const weekStartsMonday = true;

  /// Historical grouping uses the local date and IANA timezone captured at event time.
  static String localDate(DateTime localInstant) =>
      '${localInstant.year.toString().padLeft(4, '0')}-${localInstant.month.toString().padLeft(2, '0')}-${localInstant.day.toString().padLeft(2, '0')}';

  /// Returns the selected timezone's calendar date at UTC midnight. Treating
  /// it as a date value avoids daylight-saving offsets in day arithmetic.
  static DateTime todayIn(String? timezoneId) {
    try {
      final location = timezoneId == null || timezoneId.isEmpty
          ? timezone.local
          : timezone.getLocation(timezoneId);
      final now = timezone.TZDateTime.now(location);
      return DateTime.utc(now.year, now.month, now.day);
    } catch (_) {
      final now = DateTime.now();
      return DateTime.utc(now.year, now.month, now.day);
    }
  }
}
