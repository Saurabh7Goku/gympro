import '../core/dates.dart';

enum Standing {
  active('Active'), dueSoon('Due soon'), expired('Expired'), frozen('On hold'), none('No plan');

  const Standing(this.label);
  final String label;
}

Standing standingOf({String? endsOn, bool frozen = false, DateTime? now}) {
  if (frozen) return Standing.frozen;
  final end = parseDay(endsOn);
  if (end == null) return Standing.none;
  final left = daysBetween(now ?? DateTime.now(), end);
  if (left < 0) return Standing.expired;
  return left <= 7 ? Standing.dueSoon : Standing.active;
}

/// A renewal continues from the day after the current end date, so paying
/// early never loses days. A lapsed membership restarts today.
({String startsOn, String endsOn}) renewal({String? endsOn, required int months, DateTime? now}) {
  final today = dateOnly(now ?? DateTime.now());
  final end = parseDay(endsOn);
  final start = end != null && !end.isBefore(today) ? addDays(end, 1) : today;
  return (startsOn: dayKey(start), endsOn: dayKey(addDays(addMonths(start, months), -1)));
}

/// `upi://pay` link that any UPI app can open, or that can be shown as a QR.
/// Money goes straight to the gym; nothing passes through this app.
String upiLink({required String upiId, required String payee, required num amount, required String note}) => Uri(
      scheme: 'upi',
      host: 'pay',
      query: {
        'pa': upiId, 'pn': payee, 'am': amount.toStringAsFixed(2), 'cu': 'INR', 'tn': note,
      }.entries.map((e) => '${e.key}=${e.key == 'pa' ? e.value : Uri.encodeComponent(e.value)}').join('&'),
    ).toString();

/// Digits with country code, as wa.me expects. Ten digits are taken as Indian.
String? whatsappNumber(String phone) {
  var d = phone.replaceAll(RegExp(r'\D'), '');
  if (d.startsWith('00')) d = d.substring(2);
  if (d.length == 11 && d.startsWith('0')) d = d.substring(1);
  if (d.length == 10) return '91$d';
  return d.length >= 11 && d.length <= 15 ? d : null;
}

bool samePhone(String a, String b) {
  final x = whatsappNumber(a), y = whatsappNumber(b);
  return x != null && x == y;
}
