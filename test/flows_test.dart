import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gympro/core/dates.dart';
import 'package:gympro/core/doc_store.dart';
import 'package:gympro/core/local_store.dart';
import 'package:gympro/data/actions.dart';
import 'package:gympro/data/active_workout.dart';
import 'package:gympro/data/coaching.dart';
import 'package:gympro/data/demo_gym.dart';
import 'package:gympro/data/exercise_library.dart';
import 'package:gympro/data/foods.dart';
import 'package:gympro/data/moves.dart';
import 'package:gympro/data/providers.dart';
import 'package:gympro/data/session.dart';
import 'package:gympro/data/starter_programs.dart';
import 'package:gympro/logic/membership.dart';
import 'package:gympro/models/models.dart';

import 'helpers.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final library = ExerciseLibrary.parse(File('assets/exercises/library.json').readAsStringSync());
  final now = DateTime(2026, 12, 10, 9);
  late LocalStore store;
  late GymActions gym;
  Future<Member> member(String id) async => Member(id, (await store.read('gyms/g/members/$id'))!.data);
  Future<List<Payment>> payments() async => [for (final d in await store.watch('gyms/g/payments').first) Payment(d.id, d.data)];

  setUp(() {
    store = LocalStore();
    gym = GymActions(store, 'gyms/g', now: () => now);
  });
  final monthly = MembershipPlan('monthly', {'name': 'Monthly', 'months': 1, 'price': 1200});

  group('front desk', () {
    test('part payment leaves a balance, and collecting clears it', () async {
      final id = await gym.addMember(name: ' Asha ', phone: '9000000001');
      await gym.renew(await member(id), monthly, paid: 700, method: 'Cash');
      var m = await member(id);
      expect((m.name, m.due, m.endsOn, m.planName), ('Asha', 500, '2027-01-09', 'Monthly'));
      await gym.collectBalance(m, 500, 'UPI');
      m = await member(id);
      expect(m.due, 0);
      expect((await payments()).fold<num>(0, (a, p) => a + p.amount), 1200);
    });

    test('a reported UPI payment changes nothing until confirmed', () async {
      final id = await gym.addMember(name: 'Asha', phone: '9000000001');
      await gym.reportPayment(await member(id), 1200, plan: monthly, ref: '4021');
      expect((await member(id)).endsOn, isNull);
      final p = (await payments()).single;
      expect(p.confirmed, isFalse);
      await gym.confirmPayment(p, await member(id), monthly);
      expect((await member(id)).endsOn, '2027-01-09');
      expect((await member(id)).due, 0);
      expect((await payments()).single.confirmed, isTrue);
    });

    test('checking in twice records one visit', () async {
      expect(await gym.checkIn(memberId: 'm', name: 'Asha'), isTrue);
      expect(await gym.checkIn(memberId: 'm', name: 'Asha', via: 'self'), isFalse);
      expect(await store.watch('gyms/g/attendance').first, hasLength(1));
    });

    test('a hold gives the remaining days back', () async {
      await store.put('gyms/g/members/m', {'name': 'Asha', 'endsOn': '2026-12-30'});
      await gym.setFrozen(await member('m'), true);
      expect((await member('m')).standing(now), Standing.frozen);
      final later = GymActions(store, 'gyms/g', now: () => DateTime(2027, 2, 1));
      await later.setFrozen(await member('m'), false);
      expect((await member('m')).endsOn, '2027-02-21');
    });

    test('renewing while on hold keeps the saved days', () async {
      await store.put('gyms/g/members/m', {'name': 'Asha', 'endsOn': '2026-11-01', 'frozen': true, 'daysLeft': 20});
      await gym.renew(await member('m'), monthly, paid: 1200, method: 'UPI');
      final m = await member('m');
      expect((m.frozen, m.endsOn), (false, '2027-01-30'));
    });

    test('approving someone already on the books links their record', () async {
      final id = await gym.addMember(name: 'Asha', phone: '9000000001');
      await gym.renew(await member(id), monthly, paid: 1200, method: 'Cash');
      const r = Doc('uid1', {'name': 'Asha K', 'phone': '+91 90000 00001', 'email': 'a@example.com'});
      await store.put('gyms/g/requests/uid1', r.data);
      await gym.approve(r, existing: await member(id));
      final m = await member(id);
      expect((m.uid, m.name, m.planName), ('uid1', 'Asha', 'Monthly'));
      expect((await store.read('gyms/g/access/uid1'))!.data, {'role': 'member', 'memberId': id, 'name': 'Asha K'});
      expect(await store.read('gyms/g/requests/uid1'), isNull);
    });
  });

  group('workout', () {
    late ProviderContainer c;
    late ActiveWorkoutController w;
    setUp(() async {
      c = await demo(Role.member, library);
      for (final p in [workoutsProvider, myMemberProvider, meProvider, gymProgramsProvider, challengesProvider, dietsProvider, bodyProvider]) {
        c.listen(p, (_, __) {});
      }
      await c.read(workoutsProvider.future);
      w = c.read(activeWorkoutProvider.notifier);
    });
    tearDown(() => c.dispose());

    test('starts from last time, carries changes down, and saves only finished sets', () async {
      final before = c.read(workoutsProvider).value!.length;
      w.start('Test day', items: const [ProgramItem(exerciseId: 'Barbell_Squat', sets: 3, reps: '8', rest: 60)], library: library);
      final last = w.lastTime('Barbell_Squat')!.first.kg;
      var s = c.read(activeWorkoutProvider)!;
      expect(s.items.single.sets.map((x) => (x.kg, x.reps)), everyElement((last, 8)));
      w.updateSet(0, 0, s.items.single.sets.first.copyWith(kg: last + 20));
      expect(c.read(activeWorkoutProvider)!.items.single.sets.map((x) => x.kg), everyElement(last + 20));
      w.toggle(0, 0);
      expect(c.read(activeWorkoutProvider)!.restUntil, isNotNull);
      final out = await w.finish();
      expect(out!.doneSets, 1);
      expect(out.records, ['Barbell Squat']);
      await pumpEventQueue();
      expect(c.read(workoutsProvider).value!.length, before + 1);
      expect(c.read(activeWorkoutProvider), isNull);
    });

    test('an unfinished workout survives closing the app', () {
      w.start('Test day', items: const [ProgramItem(exerciseId: 'Plank', sets: 2, reps: '30')], library: library);
      w.toggle(0, 0);
      c.invalidate(activeWorkoutProvider);
      final s = c.read(activeWorkoutProvider)!;
      expect((s.name, s.done, s.total, s.items.single.sets.first.seconds), ('Test day', 1, 2, 30));
    });

    test('a chosen program wins over the assigned one, and the next day follows the last', () async {
      await pumpEventQueue();
      expect(c.read(myProgramProvider)!.id, 'demo-strength');
      final last = c.read(workoutsProvider).value!.first.name, next = c.read(nextDayProvider)!;
      final names = [for (final d in next.program.days) d.name];
      expect(next.index, (names.indexOf(last) + 1) % names.length);
      await c.read(myActionsProvider).follow(starterPrograms.first.id);
      await pumpEventQueue();
      expect(c.read(myProgramProvider)!.id, starterPrograms.first.id);
    });
  });

  test('the sample gym switches sides and keeps changes', () async {
    final c = await demo(Role.owner, library);
    addTearDown(c.dispose);
    await c.read(gymActionsProvider).save('notices', 'x', {'title': 'Hello', 'at': '2030'});
    await c.read(sessionProvider.notifier).openDemo(Role.member);
    c.listen(noticesProvider, (_, __) {});
    expect((await c.read(noticesProvider.future)).first.data.str('title'), 'Hello');
    expect(c.read(sessionProvider).memberId, DemoGym.memberId);
  });

  group('content', () {
    test('every body part is covered, with steps and coaching notes', () {
      for (final g in bodyParts.keys) {
        expect(library.find(group: g).length, greaterThanOrEqualTo(4), reason: g);
      }
      for (final e in library.all) {
        expect(e.steps, isNotEmpty, reason: e.id);
        expect(bodyParts, contains(e.group));
        expect(coaching, contains(e.family), reason: e.id);
      }
    });
    test('every photo and clip the library names is bundled', () {
      for (final e in library.all) {
        if (e.photo != null) expect(File(e.photo!).existsSync(), isTrue, reason: e.id);
        expect(e.clip != null || moveFor(e.move) != null, isTrue, reason: '${e.id} has no motion');
        if (e.move.isNotEmpty) expect(moveFor(e.move), isNotNull, reason: '${e.id}: ${e.move}');
        if (e.clipAsset != null) expect(File(e.clipAsset!).existsSync(), isTrue, reason: e.clipAsset);
      }
    });
    test('programs only use exercises that exist', () {
      for (final p in starterPrograms) {
        expect({for (final d in p.days) d.name}, hasLength(p.days.length), reason: '${p.name} needs distinct day names');
        for (final i in p.days.expand((d) => d.items)) {
          expect(library.byId, contains(i.exerciseId), reason: p.name);
        }
      }
    });
    test('food calories roughly match their protein, carbs and fat', () {
      for (final f in foods) {
        final sum = f.p * 4 + f.c * 4 + f.f * 9;
        expect((sum - f.kcal).abs(), lessThan(30 + f.kcal * .25), reason: '${f.name}: $sum against ${f.kcal}');
      }
    });
    test('search finds exercises by any mix of words', () {
      expect(library.find(query: 'dumbbell chest'), isNotEmpty);
      expect(library.find(query: 'squat').first.id, 'Barbell_Squat');
      expect(library.find(query: 'zzz'), isEmpty);
    });
    test('demo dates are never in the future for visits and payments', () {
      final today = dayKey(now);
      for (final d in DemoGym.build(now: now).entries.where((e) => e.key.contains('/attendance/') || e.key.contains('/payments/'))) {
        expect((d.value['date'] as String).compareTo(today), lessThanOrEqualTo(0), reason: d.key);
      }
    });
  });
}
