import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/dates.dart';
import '../core/doc_store.dart';
import '../logic/fitness.dart';
import '../models/models.dart';
import 'exercise_library.dart';
import 'session.dart';
import 'starter_programs.dart';

/// Today's date. Tests and demo screens can pin it.
final todayProvider = Provider<DateTime>((_) => dateOnly(DateTime.now()));

final libraryProvider = FutureProvider<ExerciseLibrary>((_) => ExerciseLibrary.load());

// Appearance

class ThemeModeController extends Notifier<ThemeMode> {
  static const _key = 'gympro.theme';
  @override
  ThemeMode build() => ThemeMode.values.firstWhere((m) => m.name == ref.read(prefsProvider).getString(_key), orElse: () => ThemeMode.system);
  void set(ThemeMode m) {
    ref.read(prefsProvider).setString(_key, m.name);
    state = m;
  }
}

final themeModeProvider = NotifierProvider<ThemeModeController, ThemeMode>(ThemeModeController.new);

// Paths

final _gym = Provider<String>((ref) => 'gyms/${ref.watch(sessionProvider.select((s) => s.gymId))}');
final _me = Provider<String>((ref) => 'users/${ref.watch(sessionProvider.select((s) => s.uid))}');
final gymPathProvider = _gym;
final userPathProvider = _me;

Stream<List<T>> _list<T>(Ref ref, String col, T Function(Doc) make,
        {Map<String, Object?> where = const {}, String? orderBy, bool desc = false, Object? from, int? limit}) =>
    ref.watch(storeProvider).watch(col, where: where, orderBy: orderBy, descending: desc, from: from, limit: limit)
        .map((l) => [for (final d in l) make(d)]);

// The gym, readable by everyone who belongs to it

final gymProvider = StreamProvider<Gym?>((ref) =>
    ref.watch(storeProvider).watchDoc(ref.watch(_gym)).map((d) => d == null ? null : Gym(d.id, d.data)));
final noticesProvider = StreamProvider<List<Doc>>((ref) => _list(ref, '${ref.watch(_gym)}/notices', (d) => d, orderBy: 'at', desc: true, limit: 30));
final classesProvider = StreamProvider<List<Doc>>((ref) => _list(ref, '${ref.watch(_gym)}/classes', (d) => d));
final bookingsProvider = StreamProvider<List<Doc>>((ref) =>
    _list(ref, '${ref.watch(_gym)}/bookings', (d) => d, orderBy: 'date', from: dayKey(ref.watch(todayProvider))));
final challengesProvider = StreamProvider<List<Doc>>((ref) => _list(ref, '${ref.watch(_gym)}/challenges', (d) => d));
final scoresProvider = StreamProvider.family<List<Doc>, String>((ref, challengeId) =>
    _list(ref, '${ref.watch(_gym)}/scores', (d) => d, where: {'challengeId': challengeId}));
final gymProgramsProvider = StreamProvider<List<Program>>((ref) => _list(ref, '${ref.watch(_gym)}/programs', (d) => Program.from(d.id, d.data)));
final dietsProvider = StreamProvider<List<DietPlan>>((ref) => _list(ref, '${ref.watch(_gym)}/diets', (d) => DietPlan(d.id, d.data)));
final clipLinksProvider = StreamProvider<Map<String, String>>((ref) => ref.watch(storeProvider)
    .watch('${ref.watch(_gym)}/clips').map((l) => {for (final d in l) d.id: d.data.str('url')}));
final plansProvider = StreamProvider<List<MembershipPlan>>((ref) =>
    _list(ref, '${ref.watch(_gym)}/plans', (d) => MembershipPlan(d.id, d.data)).map((l) => l..sort((a, b) => a.months - b.months)));

final allProgramsProvider = Provider<List<Program>>((ref) => [...?ref.watch(gymProgramsProvider).value, ...starterPrograms]);

// Staff only

final membersProvider = StreamProvider<List<Member>>((ref) =>
    _list(ref, '${ref.watch(_gym)}/members', (d) => Member(d.id, d.data)).map((l) => l..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()))));
final requestsProvider = StreamProvider<List<Doc>>((ref) => _list(ref, '${ref.watch(_gym)}/requests', (d) => d));
final leadsProvider = StreamProvider<List<Doc>>((ref) => _list(ref, '${ref.watch(_gym)}/leads', (d) => d));
final staffProvider = StreamProvider<List<Doc>>((ref) => _list(ref, '${ref.watch(_gym)}/access', (d) => d, where: {'role': 'trainer'}));
final attendanceProvider = StreamProvider<List<Doc>>((ref) =>
    _list(ref, '${ref.watch(_gym)}/attendance', (d) => d, orderBy: 'date', from: dayKey(addDays(ref.watch(todayProvider), -27))));
final paymentsProvider = StreamProvider<List<Payment>>((ref) => _list(ref, '${ref.watch(_gym)}/payments', (d) => Payment(d.id, d.data),
    orderBy: 'date', desc: true, from: dayKey(addMonths(DateTime(ref.watch(todayProvider).year, ref.watch(todayProvider).month), -5))));
final expensesProvider = StreamProvider<List<Doc>>((ref) => _list(ref, '${ref.watch(_gym)}/expenses', (d) => d,
    orderBy: 'date', desc: true, from: dayKey(addMonths(DateTime(ref.watch(todayProvider).year, ref.watch(todayProvider).month), -5))));
final memberProvider = Provider.family<Member?, String>((ref, id) =>
    ref.watch(membersProvider).value?.where((m) => m.id == id).firstOrNull);
final memberVisitsProvider = StreamProvider.family<List<Doc>, String>((ref, id) => _list(ref, '${ref.watch(_gym)}/attendance', (d) => d, where: {'memberId': id})
    .map((l) => l..sort((a, b) => b.data.str('date').compareTo(a.data.str('date')))));
final memberPaymentsProvider = StreamProvider.family<List<Payment>, String>((ref, id) =>
    _list(ref, '${ref.watch(_gym)}/payments', (d) => Payment(d.id, d.data), where: {'memberId': id}).map((l) => l..sort((a, b) => b.date.compareTo(a.date))));
/// A member's own training log, available to staff only if the member shares it.
final sharedWorkoutsProvider = StreamProvider.family<List<Workout>, String>((ref, uid) =>
    _list(ref, 'users/$uid/workouts', (d) => Workout.from(d.id, d.data), orderBy: 'startedAt', desc: true, limit: 12));

// The signed-in member

final myMemberProvider = StreamProvider<Member?>((ref) {
  final id = ref.watch(sessionProvider.select((s) => s.memberId));
  if (id == null) return Stream.value(null);
  return ref.watch(storeProvider).watchDoc('${ref.watch(_gym)}/members/$id').map((d) => d == null ? null : Member(d.id, d.data));
});
final meProvider = StreamProvider<Json>((ref) => ref.watch(storeProvider).watchDoc(ref.watch(_me)).map((d) => d?.data ?? {}));
final profileProvider = Provider<Json>((ref) => ref.watch(meProvider).value?.sub('profile') ?? {});
final workoutsProvider = StreamProvider<List<Workout>>((ref) =>
    _list(ref, '${ref.watch(_me)}/workouts', (d) => Workout.from(d.id, d.data), orderBy: 'startedAt', desc: true, limit: 200));
final bodyProvider = StreamProvider<List<Doc>>((ref) => _list(ref, '${ref.watch(_me)}/body', (d) => d, orderBy: 'date', desc: true, limit: 400).map((l) => l.reversed.toList()));
final myProgramsProvider = StreamProvider<List<Program>>((ref) => _list(ref, '${ref.watch(_me)}/programs', (d) => Program.from(d.id, d.data)));
final myFoodsProvider = StreamProvider<List<Doc>>((ref) => _list(ref, '${ref.watch(_me)}/foods', (d) => d));
final foodDayProvider = StreamProvider.family<List<FoodEntry>, String>((ref, day) =>
    _list(ref, '${ref.watch(_me)}/meals', (d) => FoodEntry(d.id, d.data), where: {'date': day}));
final foodRangeProvider = StreamProvider<List<FoodEntry>>((ref) =>
    _list(ref, '${ref.watch(_me)}/meals', (d) => FoodEntry(d.id, d.data), orderBy: 'date', from: dayKey(addDays(ref.watch(todayProvider), -6))));
final dayLogProvider = StreamProvider.family<Json, String>((ref, day) =>
    ref.watch(storeProvider).watchDoc('${ref.watch(_me)}/days/$day').map((d) => d?.data ?? {}));

final latestWeightProvider = Provider<double?>((ref) =>
    ref.watch(bodyProvider).value?.lastWhereOrNull((d) => d.data.real('kg') > 0)?.data.real('kg') ?? _positive(ref.watch(profileProvider).real('weightKg')));
double? _positive(double v) => v > 0 ? v : null;

/// Personal targets once the profile is filled in, with a trainer's diet plan
/// taking priority for calories and protein.
final targetsProvider = Provider<({Targets targets, bool personal})>((ref) {
  final p = ref.watch(profileProvider);
  final weight = ref.watch(latestWeightProvider);
  final height = p.real('heightCm'), born = p.whole('birthYear');
  var t = Targets.fallback;
  final ready = weight != null && height > 0 && born > 0;
  if (ready) {
    t = dailyTargets(weightKg: weight, heightCm: height, age: ref.watch(todayProvider).year - born, male: p.str('sex') != 'female',
        goal: Goal.of(p.strOrNull('goal')), activity: Activity.of(p.strOrNull('activity')));
  }
  final diet = ref.watch(myDietProvider);
  if (diet != null && diet.kcal > 0) {
    final protein = diet.protein > 0 ? diet.protein : t.protein;
    final fat = (diet.kcal * .27 / 9).round();
    t = Targets(kcal: diet.kcal, protein: protein, fat: fat, carbs: ((diet.kcal - protein * 4 - fat * 9) / 4).round().clamp(0, 2000), waterMl: t.waterMl);
  }
  return (targets: t, personal: ready || (diet?.kcal ?? 0) > 0);
});

final myDietProvider = Provider<DietPlan?>((ref) {
  final id = ref.watch(myMemberProvider).value?.dietId;
  return id == null ? null : ref.watch(dietsProvider).value?.where((d) => d.id == id).firstOrNull;
});

/// A program the member picked wins over the one the gym assigned.
final myProgramProvider = Provider<Program?>((ref) {
  final id = ref.watch(meProvider).value?.strOrNull('programId') ?? ref.watch(myMemberProvider).value?.programId;
  if (id == null) return null;
  return [...?ref.watch(myProgramsProvider).value, ...ref.watch(allProgramsProvider)].where((p) => p.id == id).firstOrNull;
});

/// Next day in the program, following the last one that was finished.
final nextDayProvider = Provider<({Program program, int index})?>((ref) {
  final p = ref.watch(myProgramProvider);
  if (p == null || p.days.isEmpty) return null;
  final last = ref.watch(workoutsProvider).value?.where((w) => p.days.any((d) => d.name == w.name)).firstOrNull;
  final i = last == null ? 0 : (p.days.indexWhere((d) => d.name == last.name) + 1) % p.days.length;
  return (program: p, index: i);
});

final activeDaysProvider = Provider<Set<String>>((ref) {
  final s = ref.watch(sessionProvider);
  return {
    for (final w in ref.watch(workoutsProvider).value ?? const <Workout>[]) dayKey(w.startedAt),
    if (s.memberId != null) for (final v in ref.watch(memberVisitsProvider(s.memberId!)).value ?? const <Doc>[]) v.data.str('date'),
  };
});

extension LastWhere<T> on List<T> {
  T? lastWhereOrNull(bool Function(T) test) {
    for (var i = length - 1; i >= 0; i--) {
      if (test(this[i])) return this[i];
    }
    return null;
  }
}

/// Best estimated one-rep max, or most reps when no weight was used.
typedef Best = ({double kg, int reps, double? max, DateTime on});

Map<String, Best> bestLifts(List<Workout> workouts) {
  final out = <String, Best>{};
  for (final w in workouts.reversed) {
    for (final e in w.items) {
      for (final s in e.sets.where((s) => s.done && s.reps > 0)) {
        final b = out[e.exerciseId];
        if (b == null || beats(s, b)) out[e.exerciseId] = (kg: s.kg, reps: s.reps, max: estimatedMax(s.kg, s.reps), on: w.startedAt);
      }
    }
  }
  return out;
}

bool beats(LoggedSet s, Best b) {
  final m = estimatedMax(s.kg, s.reps);
  if (m != null && b.max != null) return m > b.max! + .01;
  if (m != null) return s.kg > b.kg;
  if (b.max != null) return false;
  return s.kg > b.kg || (s.kg == b.kg && s.reps > b.reps);
}

int pointsFor(Workout w) => workoutPoints(sets: w.doneSets, records: w.records.length, cardioMinutes: w.kind == 'strength' ? 0 : w.minutes);
final pointsProvider = Provider<int>((ref) => (ref.watch(workoutsProvider).value ?? const <Workout>[]).fold(0, (a, w) => a + pointsFor(w)));

final bestsProvider = Provider<Map<String, Best>>((ref) => bestLifts(ref.watch(workoutsProvider).value ?? const []));
