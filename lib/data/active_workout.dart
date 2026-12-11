import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/doc_store.dart';
import '../models/models.dart';
import 'actions.dart';
import 'exercise_library.dart';
import 'providers.dart';
import 'session.dart';

class ActiveWorkout {
  const ActiveWorkout({required this.name, required this.startedAt, required this.items, this.restUntil, this.restTotal = 0});
  factory ActiveWorkout.from(Json j) => ActiveWorkout(
      name: j.str('name'), startedAt: j.time('startedAt') ?? DateTime.now(), items: [for (final i in j.maps('items')) LoggedExercise.from(i)],
      restUntil: j.time('restUntil'), restTotal: j.whole('restTotal'));
  final String name;
  final DateTime startedAt;
  final List<LoggedExercise> items;
  final DateTime? restUntil;
  final int restTotal;

  int get done => items.fold(0, (a, e) => a + e.sets.where((s) => s.done).length);
  int get total => items.fold(0, (a, e) => a + e.sets.length);

  ActiveWorkout copy({List<LoggedExercise>? items, DateTime? restUntil, int? restTotal, bool clearRest = false}) => ActiveWorkout(
      name: name, startedAt: startedAt, items: items ?? this.items,
      restUntil: clearRest ? null : restUntil ?? this.restUntil, restTotal: restTotal ?? this.restTotal);

  Json toJson() => {
        'name': name, 'startedAt': startedAt.toUtc().toIso8601String(), 'items': [for (final i in items) i.toJson()],
        if (restUntil != null) 'restUntil': restUntil!.toUtc().toIso8601String(), 'restTotal': restTotal,
      };
}

final activeWorkoutProvider = NotifierProvider<ActiveWorkoutController, ActiveWorkout?>(ActiveWorkoutController.new);

/// The workout in progress. Saved on every change, so closing the app or a
/// flat battery does not lose the session.
class ActiveWorkoutController extends Notifier<ActiveWorkout?> {
  late String _key;

  @override
  ActiveWorkout? build() {
    _key = 'gympro.active.${ref.watch(sessionProvider.select((s) => s.uid))}';
    final raw = ref.read(prefsProvider).getString(_key);
    if (raw == null) return null;
    try {
      return ActiveWorkout.from(Json.from(jsonDecode(raw) as Map));
    } catch (_) {
      return null;
    }
  }

  void _set(ActiveWorkout? w) {
    state = w;
    final prefs = ref.read(prefsProvider);
    w == null ? prefs.remove(_key) : prefs.setString(_key, jsonEncode(w.toJson()));
  }

  void start(String name, {List<ProgramItem> items = const [], required ExerciseLibrary library}) => _set(ActiveWorkout(
      name: name, startedAt: DateTime.now(), items: [for (final i in items) if (library.byId[i.exerciseId] != null) _build(library.byId[i.exerciseId]!, i)]));

  /// Starts each set from what was lifted last time.
  LoggedExercise _build(Exercise e, ProgramItem p) {
    final last = lastTime(e.id);
    final target = int.tryParse(RegExp(r'\d+').firstMatch(p.reps)?.group(0) ?? '') ?? 10;
    return LoggedExercise(
      exerciseId: e.id, name: e.name, group: e.group, rest: p.rest, target: e.timed ? '${p.reps} s' : '${p.reps} reps',
      sets: [
        for (var i = 0; i < p.sets; i++)
          LoggedSet(kg: last == null || last.isEmpty ? 0 : last[i < last.length ? i : last.length - 1].kg, reps: e.timed ? 0 : target, seconds: e.timed ? target : 0),
      ],
    );
  }

  List<LoggedSet>? lastTime(String exerciseId) {
    for (final w in ref.read(workoutsProvider).value ?? const <Workout>[]) {
      for (final e in w.items) {
        if (e.exerciseId == exerciseId) return [for (final s in e.sets) if (s.done) s];
      }
    }
    return null;
  }

  void _items(List<LoggedExercise> Function(List<LoggedExercise>) change) {
    final w = state;
    if (w != null) _set(w.copy(items: change([...w.items])));
  }

  void addExercise(Exercise e) => _items((l) => l..add(_build(e, const ProgramItem(exerciseId: ''))));
  void removeExercise(int i) => _items((l) => l..removeAt(i));
  void swap(int i, Exercise e) => _items((l) => l..[i] = _build(e, ProgramItem(exerciseId: e.id, sets: l[i].sets.length, rest: l[i].rest)));

  void addSet(int i) => _items((l) {
        final last = l[i].sets.lastOrNull;
        return l..[i] = l[i].withSets([...l[i].sets, (last ?? const LoggedSet(reps: 10)).copyWith(done: false)]);
      });
  void removeSet(int i, int s) => _items((l) => l..[i] = l[i].withSets([...l[i].sets]..removeAt(s)));

  void updateSet(int i, int s, LoggedSet set) => _items((l) {
        final sets = [...l[i].sets];
        final before = sets[s];
        sets[s] = set;
        // Carry a new weight or rep count down to sets that are still to do.
        for (var n = s + 1; n < sets.length; n++) {
          if (sets[n].done) continue;
          if (sets[n].kg == before.kg) sets[n] = sets[n].copyWith(kg: set.kg);
          if (sets[n].reps == before.reps) sets[n] = sets[n].copyWith(reps: set.reps);
        }
        return l..[i] = l[i].withSets(sets);
      });

  void toggle(int i, int s) {
    final w = state!;
    final set = w.items[i].sets[s];
    _items((l) {
      final sets = [...l[i].sets]..[s] = set.copyWith(done: !set.done);
      return l..[i] = l[i].withSets(sets);
    });
    if (!set.done && state!.done < state!.total) rest(w.items[i].rest);
  }

  void rest(int seconds) {
    final w = state;
    if (w != null && seconds > 0) _set(w.copy(restUntil: DateTime.now().add(Duration(seconds: seconds)), restTotal: seconds));
  }

  void extendRest(int seconds) {
    final w = state;
    if (w?.restUntil == null) return;
    _set(w!.copy(restUntil: w.restUntil!.add(Duration(seconds: seconds)), restTotal: w.restTotal + seconds));
  }

  void endRest() {
    final w = state;
    if (w != null) _set(w.copy(clearRest: true));
  }

  void discard() => _set(null);

  /// Saves only the sets that were ticked off.
  Future<Workout?> finish() async {
    final w = state;
    if (w == null) return null;
    final items = [
      for (final e in w.items)
        if (e.sets.any((s) => s.done)) e.withSets([for (final s in e.sets) if (s.done) s]),
    ];
    if (items.isEmpty) {
      discard();
      return null;
    }
    final bests = ref.read(bestsProvider);
    final records = [
      for (final e in items)
        if (bests[e.exerciseId] case final b? when e.sets.any((s) => s.reps > 0 && beats(s, b))) e.name,
    ];
    final minutes = DateTime.now().difference(w.startedAt).inMinutes.clamp(1, 300);
    final out = Workout(id: newId(), name: w.name, startedAt: w.startedAt, minutes: minutes, items: items, records: records);
    await ref.read(myActionsProvider).save('workouts', out.id, {
      'name': out.name, 'startedAt': w.startedAt.toUtc().toIso8601String(), 'minutes': minutes, 'kind': 'strength', 'records': records,
      'items': [for (final i in items) i.toJson()],
    });
    _set(null);
    return out;
  }
}
