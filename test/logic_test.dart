import 'package:flutter_test/flutter_test.dart';
import 'package:gympro/core/dates.dart';
import 'package:gympro/data/actions.dart';
import 'package:gympro/data/providers.dart';
import 'package:gympro/features/shared/gym_parts.dart';
import 'package:gympro/features/shared/scan_screen.dart';
import 'package:gympro/logic/fitness.dart';
import 'package:gympro/logic/membership.dart';
import 'package:gympro/models/models.dart';

void main() {
  group('dates', () {
    test('adding months keeps to the last day of a short month', () {
      expect(dayKey(addMonths(DateTime(2026, 1, 31), 1)), '2026-02-28');
      expect(dayKey(addMonths(DateTime(2028, 1, 31), 1)), '2028-02-29');
      expect(dayKey(addMonths(DateTime(2026, 1, 31), -2)), '2025-11-30');
    });
    test('weeks start on Monday', () => expect(dayKey(mondayOf(DateTime(2026, 12, 13))), '2026-12-07'));
    test('phrases read well inside a sentence', () {
      final now = DateTime(2026, 12, 10);
      expect(dayPhrase(DateTime(2026, 12, 9), now), 'yesterday');
      expect(dayPhrase(DateTime(2026, 11, 16), now), '16 Nov');
    });
    test('money uses Indian grouping and puts the minus first', () {
      expect(money(123456), '₹1,23,456');
      expect(money(-13618), '-₹13,618');
    });
    test('clock', () => expect([clock(5), clock(90), clock(3725)], ['0:05', '1:30', '1:02:05']));
  });

  group('membership', () {
    final now = DateTime(2026, 12, 10);
    test('standing at each boundary', () {
      Standing at(String d) => standingOf(endsOn: d, now: now);
      expect(at('2026-12-09'), Standing.expired);
      expect(at('2026-12-10'), Standing.dueSoon);
      expect(at('2026-12-17'), Standing.dueSoon);
      expect(at('2026-12-18'), Standing.active);
      expect(standingOf(now: now), Standing.none);
      expect(standingOf(endsOn: '2026-12-01', frozen: true, now: now), Standing.frozen);
    });
    test('renewing early continues, renewing late restarts today', () {
      expect(renewal(endsOn: '2026-12-20', months: 1, now: now), (startsOn: '2026-12-21', endsOn: '2027-01-20'));
      expect(renewal(endsOn: '2026-12-10', months: 1, now: now), (startsOn: '2026-12-11', endsOn: '2027-01-10'));
      expect(renewal(endsOn: '2026-12-01', months: 3, now: now), (startsOn: '2026-12-10', endsOn: '2027-03-09'));
    });
    test('UPI link keeps the ID readable and encodes the rest', () {
      final l = upiLink(upiId: 'iron@okbank', payee: 'Iron & Yard', amount: 1200, note: 'Aarav Monthly');
      expect(l, startsWith('upi://pay?pa=iron@okbank'));
      expect(l, contains('pn=Iron%20%26%20Yard'));
      expect(l, contains('am=1200.00'));
      expect(Uri.parse(l).queryParameters['pn'], 'Iron & Yard');
    });
    test('phone numbers', () {
      expect(whatsappNumber('90000 00001'), '919000000001');
      expect(whatsappNumber('+91 90000-00001'), '919000000001');
      expect(whatsappNumber('090000 00001'), '919000000001');
      expect(whatsappNumber('12345'), isNull);
      expect(samePhone('9000000001', '+919000000001'), isTrue);
      expect(samePhone('', ''), isFalse);
    });
  });

  group('fitness', () {
    test('plates for a loaded bar', () {
      expect(platesPerSide(100).plates, [25, 15]);
      expect(platesPerSide(62.5).plates, [20, 1.25]);
      expect(platesPerSide(20).plates, isEmpty);
      expect(platesPerSide(61).left, closeTo(.5, 1e-9));
    });
    test('one-rep max is only estimated up to 12 reps', () {
      expect(estimatedMax(100, 1), 100);
      expect(estimatedMax(100, 10), closeTo(133.33, .01));
      expect(estimatedMax(100, 13), isNull);
      expect(estimatedMax(0, 5), isNull);
    });
    test('targets never drop below a safe floor, and under 18s get no deficit', () {
      Targets t(int age, Goal g, {double kg = 45}) => dailyTargets(weightKg: kg, heightCm: 150, age: age, male: false, goal: g, activity: Activity.light);
      expect(t(70, Goal.lose).kcal, greaterThanOrEqualTo(1200));
      expect(t(15, Goal.lose).kcal, t(15, Goal.maintain).kcal);
      expect(t(30, Goal.gain).kcal, greaterThan(t(30, Goal.maintain).kcal));
    });
    test('streak counts weeks with two days and forgives the current week', () {
      final now = DateTime(2026, 12, 10);
      expect(weekStreak(['2026-12-01', '2026-12-03', '2026-11-24', '2026-11-25'], now: now), 2);
      expect(weekStreak(['2026-12-08', '2026-12-09', '2026-12-01', '2026-12-03'], now: now), 2);
      expect(weekStreak(['2026-11-24', '2026-11-25'], now: now), 0);
    });
    test('a set beats the best by estimated max', () {
      final Best b = (kg: 80, reps: 5, max: estimatedMax(80, 5), on: DateTime(2026));
      expect(beats(const LoggedSet(kg: 80, reps: 6, done: true), b), isTrue);
      expect(beats(const LoggedSet(kg: 80, reps: 5, done: true), b), isFalse);
      expect(beats(const LoggedSet(kg: 85, reps: 1, done: true), b), isFalse);
    });
  });

  test('CSV quotes commas and disarms formulas', () {
    expect(GymActions.csv([['Name', 'Amount'], ['Rao, A', 1200], ['=HYPERLINK("x")', -5]]), 'Name,Amount\r\n"Rao, A",1200\r\n"\'=HYPERLINK(""x"")",-5');
  });

  test('check-in codes only work for their own gym', () {
    expect(GymCode.isPoster(GymCode.poster('a'), 'a'), isTrue);
    expect(GymCode.isPoster(GymCode.poster('a'), 'b'), isFalse);
    expect(GymCode.memberIn(GymCode.member('a', 'm1'), 'a'), 'm1');
    expect(GymCode.memberIn(GymCode.member('a', 'm1'), 'b'), isNull);
    expect(GymCode.memberIn('https://example.com', 'a'), isNull);
  });

  test('the next class is today until it starts, then next week', () {
    const c = {'weekday': 4, 'time': '18:30'};
    expect(nextClass(c, DateTime(2026, 12, 10, 12)), DateTime(2026, 12, 10, 18, 30));
    expect(nextClass(c, DateTime(2026, 12, 10, 19)), DateTime(2026, 12, 17, 18, 30));
    expect(nextClass(const {'weekday': 1, 'time': '06:00'}, DateTime(2026, 12, 10)), DateTime(2026, 12, 14, 6));
  });
}
