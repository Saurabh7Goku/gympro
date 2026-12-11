import 'dart:math';

import '../core/dates.dart';
import '../core/doc_store.dart';
import '../logic/membership.dart';

/// Sample data for trying the app without an account. Names and numbers are
/// invented. Dates are relative to the day the demo is opened.
abstract final class DemoGym {
  static const gymId = 'demo', ownerUid = 'demo-owner', memberUid = 'demo-member', memberId = 'm0';
  static const ownerName = 'Meera Kulkarni', memberName = 'Aarav Shah';

  static const _names = [
    memberName, 'Priya Nair', 'Rohan Mehta', 'Sana Khan', 'Vikram Singh', 'Ananya Iyer', 'Kabir Malhotra', 'Neha Joshi', 'Arjun Reddy', 'Pooja Desai',
    'Farhan Ali', 'Divya Menon', 'Karan Gill', 'Ishita Bose', 'Manish Patel', 'Ritu Agarwal', 'Dev Kapoor', 'Sneha Rao', 'Imran Sheikh', 'Tara Pillai',
    'Nikhil Jain', 'Aditi Verma', 'Joseph Dsouza', 'Lakshmi Krishnan', 'Harsh Thakur', 'Zoya Merchant',
  ];

  static Map<String, Json> build({DateTime? now}) {
    final today = dateOnly(now ?? DateTime.now());
    final r = Random(7);
    final docs = <String, Json>{};
    const g = 'gyms/$gymId';
    String at(DateTime d, int h, int m) => DateTime(d.year, d.month, d.day, h, m).toUtc().toIso8601String();

    docs[g] = {
      'name': 'Iron Yard', 'ownerUid': ownerUid, 'code': 'YARD24', 'phone': '90000 00001', 'address': '12 Station Road',
      'hours': 'Monday to Saturday 5:30 am to 10 pm, Sunday 7 am to 1 pm', 'upiId': 'ironyard@example',
    };
    const plans = {'monthly': ('Monthly', 1, 1200), 'quarterly': ('Quarterly', 3, 3200), 'half': ('Half-yearly', 6, 5800), 'yearly': ('Yearly', 12, 10500)};
    for (final p in plans.entries) {
      docs['$g/plans/${p.key}'] = {'name': p.value.$1, 'months': p.value.$2, 'price': p.value.$3};
    }

    // Members, spread across every standing.
    const endOffsets = [23, 46, 5, -3, 88, 12, 2, 130, -11, 34, 61, 7, 19, -1, 240, 27, 4, 72, 15, 108, -24, 41, 29, 9, 55, 17];
    var pay = 0;
    for (var i = 0; i < _names.length; i++) {
      // The shortest plan that can still have this many days left.
      final key = endOffsets[i] > 180 ? 'yearly' : endOffsets[i] > 88 ? 'half' : endOffsets[i] > 28 || i % 10 == 3 ? 'quarterly' : 'monthly';
      final plan = plans[key]!;
      final ends = addDays(today, endOffsets[i]);
      final joined = addDays(today, -(40 + (i * 37) % 420));
      docs['$g/members/m$i'] = {
        'name': _names[i], 'phone': '90000 00${(100 + i).toString().padLeft(3, '0')}', 'joinedOn': dayKey(joined), 'planId': key, 'planName': plan.$1,
        'startsOn': dayKey(addDays(addMonths(ends, -plan.$2), 1)), 'endsOn': dayKey(ends),
        'due': i == 6 ? 500 : i == 13 ? 1200 : i == 17 ? 800 : 0, 'frozen': i == 24, if (i == 24) 'daysLeft': 55,
        if (i % 3 == 0) 'programId': 'demo-strength', if (i == 0) ...{'uid': memberUid, 'dietId': 'demo-diet', 'trainerUid': 'demo-trainer'},
        if (i == 4) 'notes': 'Old left shoulder injury. Avoid behind-the-neck presses.',
      };
      // Past payments, back to five months ago.
      for (var d = addDays(addMonths(ends, -plan.$2), 1 - r.nextInt(3)), n = 0; n < 6 && daysBetween(d, today) < 160; n++, d = addMonths(d, -plan.$2)) {
        if (d.isAfter(today) || d.isBefore(addDays(joined, -200))) continue;
        docs['$g/payments/p${pay++}'] = {
          'memberId': 'm$i', 'memberName': _names[i], 'amount': plan.$3, 'method': const ['UPI', 'UPI', 'Cash', 'UPI', 'Card'][r.nextInt(5)],
          'date': dayKey(d), 'at': at(d, 9, 0), 'status': 'confirmed', 'note': plan.$1, 'planId': key, 'ref': '',
        };
      }
    }
    docs['$g/payments/p-pending'] = {
      'memberId': 'm8', 'memberName': 'Arjun Reddy', 'amount': 1200, 'method': 'UPI', 'date': dayKey(today), 'at': at(today, 8, 12),
      'status': 'submitted', 'note': 'Monthly', 'planId': 'monthly', 'ref': '4021 8837 1265',
    };

    // Four weeks of visits, busiest at 6 to 8 in the morning and evening.
    const hours = [6, 6, 7, 7, 7, 8, 9, 11, 17, 18, 18, 18, 19, 19, 19, 20, 21];
    for (var back = 27; back >= 0; back--) {
      final day = addDays(today, -back);
      for (var i = 0; i < _names.length; i++) {
        final keen = i == 0 ? (day.weekday == 7 ? 0.0 : .62) : .25 + (i % 5) * .1;
        if (standingOf(endsOn: docs['$g/members/m$i']!['endsOn'] as String, now: day) == Standing.expired || i == 24) continue;
        if (r.nextDouble() > keen * (day.weekday == 7 ? .4 : 1) || (back == 0 && (i == 0 || i > 14))) continue;
        docs['$g/attendance/${dayKey(day)}_m$i'] = {
          'memberId': 'm$i', 'memberName': _names[i], 'date': dayKey(day), 'via': i.isEven ? 'self' : 'desk',
          'at': at(day, back == 0 ? const [6, 7, 7, 8][i % 4] : hours[r.nextInt(hours.length)], r.nextInt(60)),
        };
      }
    }

    docs['$g/requests/req1'] = {'name': 'Yash Chauhan', 'phone': '90000 00401', 'email': 'yash@example.com', 'date': dayKey(today)};
    docs['$g/access/$ownerUid'] = {'role': 'owner', 'name': ownerName};
    docs['$g/access/$memberUid'] = {'role': 'member', 'memberId': memberId, 'name': memberName};
    docs['$g/access/demo-trainer'] = {'role': 'trainer', 'name': 'Sameer Kale'};
    docs['$g/leads/l1'] = {'name': 'Ritika Sharma', 'phone': '90000 00501', 'source': 'Walk-in', 'followUp': dayKey(today), 'status': 'open', 'note': 'Wants early morning slots'};
    docs['$g/leads/l2'] = {'name': 'Amit Dubey', 'phone': '90000 00502', 'source': 'Instagram', 'followUp': dayKey(addDays(today, 2)), 'status': 'open', 'note': 'Asked about couple pricing'};
    for (var m = 0; m < 6; m++) {
      final first = addMonths(DateTime(today.year, today.month), -m);
      docs['$g/expenses/rent$m'] = {'name': 'Rent', 'amount': 12000, 'date': dayKey(first)};
      final bill = addDays(first, 4);
      if (!bill.isAfter(today)) docs['$g/expenses/power$m'] = {'name': 'Electricity', 'amount': 2400 + r.nextInt(900), 'date': dayKey(bill)};
    }
    docs['$g/notices/n1'] = {'title': 'New squat rack is in', 'body': 'The second rack is next to the cable station. Please re-rack plates after your sets.', 'at': at(addDays(today, -1), 10, 0)};
    docs['$g/notices/n2'] = {'title': 'Sunday timing', 'body': 'We open at 7 am and close at 1 pm on Sundays.', 'at': at(addDays(today, -6), 18, 0)};
    const classes = [('Strength basics', 1, '07:00', 'Sameer Kale', 12), ('Yoga', 2, '06:30', 'Leela Nambiar', 15), ('HIIT', 3, '19:00', 'Sameer Kale', 14),
      ('Yoga', 4, '06:30', 'Leela Nambiar', 15), ('Zumba', 5, '18:30', 'Rhea Paul', 20), ('Mobility', 6, '08:00', 'Sameer Kale', 10)];
    for (var i = 0; i < classes.length; i++) {
      final c = classes[i];
      docs['$g/classes/c$i'] = {'name': c.$1, 'weekday': c.$2, 'time': c.$3, 'coach': c.$4, 'spots': c.$5, 'minutes': 50};
      final next = addDays(today, (c.$2 - today.weekday) % 7);
      for (var m = 1; m < 4 + i; m++) {
        docs['$g/bookings/c${i}_${dayKey(next)}_m$m'] = {'classId': 'c$i', 'date': dayKey(next), 'memberId': 'm$m', 'memberName': _names[m]};
      }
    }
    final month = DateTime(today.year, today.month);
    docs['$g/challenges/ch1'] = {'title': 'Show up 16 times this month', 'metric': 'visits', 'target': 16, 'startsOn': dayKey(month), 'endsOn': dayKey(addDays(addMonths(month, 1), -1))};
    for (var i = 1; i < 9; i++) {
      final visits = docs.keys.where((k) => k.startsWith('$g/attendance/${dayKey(month).substring(0, 7)}') && k.endsWith('_m$i')).length;
      if (visits > 0) docs['$g/scores/ch1_m$i'] = {'challengeId': 'ch1', 'memberId': 'm$i', 'name': _names[i], 'value': visits};
    }
    docs['$g/diets/demo-diet'] = {
      'name': 'Lean muscle, vegetarian', 'kcal': 2400, 'protein': 130, 'about': 'Spread protein over four meals. Swap freely within each meal.',
      'meals': [
        {'name': 'Breakfast', 'time': '8:00 am', 'items': 'Moong dal chilla x3 with paneer filling, 1 glass milk'},
        {'name': 'Lunch', 'time': '1:00 pm', 'items': '3 rotis, dal, soya or paneer sabzi, salad, curd'},
        {'name': 'Before training', 'time': '5:30 pm', 'items': 'Banana and black coffee'},
        {'name': 'After training', 'time': '7:45 pm', 'items': '1 scoop whey in water'},
        {'name': 'Dinner', 'time': '9:00 pm', 'items': 'Rice, rajma or chole, vegetables'},
      ],
    };
    ({String ex, int sets, String reps, int rest}) x(String e, int s, String rp, [int rs = 90]) => (ex: e, sets: s, reps: rp, rest: rs);
    final days = {
      'Push day': [x('Barbell_Bench_Press_-_Medium_Grip', 4, '8', 120), x('Incline_Dumbbell_Press', 3, '10'), x('Dumbbell_Shoulder_Press', 3, '10'), x('Side_Lateral_Raise', 3, '15', 60), x('Triceps_Pushdown', 3, '12', 60)],
      'Pull day': [x('Barbell_Deadlift', 3, '5', 150), x('Wide-Grip_Lat_Pulldown', 3, '10'), x('Seated_Cable_Rows', 3, '12'), x('Barbell_Curl', 3, '10', 60)],
      'Leg day': [x('Barbell_Squat', 4, '8', 150), x('Romanian_Deadlift', 3, '10', 120), x('Leg_Extensions', 3, '15', 60), x('Standing_Calf_Raises', 4, '15', 60)],
    };
    docs['$g/programs/demo-strength'] = {
      'name': 'Iron Yard strength', 'level': 'Intermediate', 'about': 'Our house program. Add 2.5 kg when you hit every rep in every set.',
      'days': [for (final d in days.entries) {'name': d.key, 'items': [for (final i in d.value) {'ex': i.ex, 'sets': i.sets, 'reps': i.reps, 'rest': i.rest}]}],
    };

    // The demo member's own records.
    const u = 'users/$memberUid';
    docs[u] = {
      'name': memberName, 'email': 'aarav@example.com', 'gymId': gymId, 'share': true,
      'profile': {'sex': 'male', 'birthYear': today.year - 27, 'heightCm': 176, 'weightKg': 74.5, 'goal': 'gain', 'activity': 'light', 'goalKg': 78},
    };
    docs['users/$ownerUid'] = {'name': ownerName, 'email': 'meera@example.com', 'gymId': gymId};
    const base = {
      'Barbell_Bench_Press_-_Medium_Grip': (52.5, 'Barbell Bench Press', 'chest'), 'Incline_Dumbbell_Press': (16.0, 'Incline Dumbbell Press', 'chest'),
      'Dumbbell_Shoulder_Press': (14.0, 'Dumbbell Shoulder Press', 'shoulders'), 'Side_Lateral_Raise': (6.0, 'Side Lateral Raise', 'shoulders'),
      'Triceps_Pushdown': (22.5, 'Triceps Pushdown', 'triceps'), 'Barbell_Deadlift': (85.0, 'Barbell Deadlift', 'back'),
      'Wide-Grip_Lat_Pulldown': (45.0, 'Wide-Grip Lat Pulldown', 'back'), 'Seated_Cable_Rows': (40.0, 'Seated Cable Rows', 'back'),
      'Barbell_Curl': (22.5, 'Barbell Curl', 'biceps'), 'Barbell_Squat': (67.5, 'Barbell Squat', 'quads'),
      'Romanian_Deadlift': (55.0, 'Romanian Deadlift', 'hamstrings'), 'Leg_Extensions': (35.0, 'Leg Extensions', 'quads'), 'Standing_Calf_Raises': (50.0, 'Standing Calf Raises', 'calves'),
    };
    var n = 0;
    for (var back = 55; back >= 1; back--) {
      final day = addDays(today, -back);
      final slot = const {1: 0, 3: 1, 5: 2, 6: 0}[day.weekday];
      if (slot == null || (day.weekday == 6 && back % 2 == 0)) continue;
      final name = days.keys.elementAt(n % 3);
      final step = (n ~/ 3) * 1.25;
      docs['$u/workouts/w$n'] = {
        'name': name, 'startedAt': at(day, 18, 10 + n % 20), 'minutes': 48 + r.nextInt(18), 'kind': 'strength', 'records': n > 2 && n % 4 == 0 ? [base[days[name]!.first.ex]!.$2] : <String>[],
        'items': [
          for (final i in days[name]!)
            {
              'ex': i.ex, 'name': base[i.ex]!.$2, 'g': base[i.ex]!.$3, 'rest': i.rest, 'target': '${i.reps} reps',
              'sets': [for (var s = 0; s < i.sets; s++) {'kg': base[i.ex]!.$1 + ((step * (base[i.ex]!.$1 > 40 ? 2 : 1)) / 2.5).floor() * 2.5, 'reps': max(3, int.parse(i.reps) - (s == i.sets - 1 ? r.nextInt(3) : 0)), 'done': true}],
            },
        ],
      };
      n++;
    }
    for (var week = 11; week >= 0; week--) {
      final d = addDays(today, -week * 7 - 1);
      docs['$u/body/${dayKey(d)}'] = {
        'date': dayKey(d), 'kg': double.parse((74.5 - week * .22 + (r.nextDouble() - .5) * .5).toStringAsFixed(1)),
        if (week % 4 == 0) ...{'waist': 84 - (2 - week / 4) * .5, 'chest': 98 + (2 - week / 4) * .75, 'arm': 34 + (2 - week / 4) * .4},
      };
    }
    void ate(int back, String meal, String name, String serving, double kcal, double p, double c, double f, [double qty = 1]) {
      docs['$u/meals/f${docs.length}'] = {'date': dayKey(addDays(today, -back)), 'meal': meal, 'name': name, 'serving': serving, 'kcal': kcal, 'p': p, 'c': c, 'f': f, 'qty': qty};
    }
    for (var back = 6; back >= 0; back--) {
      ate(back, 'Breakfast', 'Moong dal chilla', '1 piece, 90 g', 135, 8.5, 18, 3, 3);
      ate(back, 'Breakfast', 'Milk, toned', '1 glass, 250 ml', 145, 8, 12, 7.5);
      ate(back, 'Lunch', 'Roti (chapati)', '1 medium, 40 g', 120, 3.5, 22, 2, back.isEven ? 3 : 4);
      ate(back, 'Lunch', 'Dal tadka', '1 bowl, 200 g', 190, 10, 25, 6);
      if (back == 0) continue;
      ate(back, 'Lunch', 'Paneer', '100 g', 290, 18, 4, 23);
      ate(back, 'Snacks', 'Whey protein', '1 scoop, 30 g', 120, 24, 3, 1.5);
      ate(back, 'Dinner', 'White rice, cooked', '1 cup, 160 g', 205, 4.3, 45, .4, 2);
      ate(back, 'Dinner', back.isEven ? 'Rajma' : 'Chole', '1 bowl, 200 g', back.isEven ? 230 : 270, 12, back.isEven ? 34 : 37, back.isEven ? 5 : 8, back % 3 == 0 ? 1 : 1.5);
      docs['$u/days/${dayKey(addDays(today, -back))}'] = {'waterMl': 1750 + r.nextInt(5) * 250};
    }
    docs['$u/days/${dayKey(today)}'] = {'waterMl': 1000};
    return docs;
  }
}
