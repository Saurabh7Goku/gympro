import 'package:intl/intl.dart';

/// Calendar days are stored as `yyyy-MM-dd` so they sort and never shift with
/// the time zone.
String dayKey(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

DateTime dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);
DateTime? parseDay(String? s) => s == null || s.isEmpty ? null : DateTime.tryParse(s);

/// Whole calendar days between two dates, unaffected by daylight saving.
int daysBetween(DateTime a, DateTime b) =>
    DateTime.utc(b.year, b.month, b.day).difference(DateTime.utc(a.year, a.month, a.day)).inDays;

DateTime addDays(DateTime d, int n) => DateTime(d.year, d.month, d.day + n);

/// 31 January plus one month is the last day of February, not 3 March.
DateTime addMonths(DateTime d, int n) {
  final last = DateTime(d.year, d.month + n + 1, 0).day;
  return DateTime(d.year, d.month + n, d.day > last ? last : d.day);
}

DateTime mondayOf(DateTime d) => addDays(dateOnly(d), 1 - d.weekday);

String niceDay(DateTime d) => DateFormat('d MMM').format(d);
String niceDate(DateTime d) => DateFormat('d MMM yyyy').format(d);
String niceWeekday(DateTime d) => DateFormat('EEEE').format(d);
String niceTime(DateTime d) => DateFormat('h:mm a').format(d).toLowerCase();

String relativeDay(DateTime d, [DateTime? now]) {
  final n = daysBetween(now ?? DateTime.now(), d);
  return switch (n) {
    0 => 'Today',
    1 => 'Tomorrow',
    -1 => 'Yesterday',
    _ when n < 0 && n > -7 => '${-n} days ago',
    _ => niceDay(d),
  };
}

/// The same, for use inside a sentence: "today" but still "16 Nov".
String dayPhrase(DateTime d, [DateTime? now]) {
  final s = relativeDay(d, now);
  return RegExp(r'^[0-9]').hasMatch(s) ? s : s.toLowerCase();
}

const weekdayNames = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];

final _money = NumberFormat.decimalPattern('en_IN');
String money(num v, [String symbol = '₹']) => '${v.round() < 0 ? '-' : ''}$symbol${_money.format(v.round().abs())}';

String grouped(num v) => _money.format(v.round());

String kg(double v) => v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toStringAsFixed(v * 10 == (v * 10).roundToDouble() ? 1 : 2);
String clock(int seconds) {
  final m = seconds ~/ 60, s = seconds % 60;
  return m >= 60 ? '${m ~/ 60}:${(m % 60).toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}' : '$m:${s.toString().padLeft(2, '0')}';
}
