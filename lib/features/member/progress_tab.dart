import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app.dart';
import '../../core/dates.dart';
import '../../core/doc_store.dart';
import '../../data/actions.dart';
import '../../data/exercise_library.dart';
import '../../data/providers.dart';
import '../../logic/fitness.dart';
import '../../models/models.dart';
import '../../theme/app_theme.dart';
import '../../ui/charts.dart';
import '../../ui/kit.dart';
import '../../ui/look.dart';
import 'exercise_screens.dart';
import 'photos_screen.dart';
import 'today_tab.dart';

class ProgressTab extends ConsumerStatefulWidget {
  const ProgressTab({super.key});
  @override
  ConsumerState<ProgressTab> createState() => _ProgressTabState();
}

class _ProgressTabState extends ConsumerState<ProgressTab> {
  int _view = 0;

  @override
  Widget build(BuildContext context) => PageList(maxWidth: roomy(context) ? 1240 : 760, children: [
        const TabHeader('Progress'),
        SegmentedButton(
          showSelectedIcon: false,
          segments: const [ButtonSegment(value: 0, label: Text('Training')), ButtonSegment(value: 1, label: Text('Body')), ButtonSegment(value: 2, label: Text('History'))],
          selected: {_view},
          onSelectionChanged: (s) => setState(() => _view = s.first),
        ),
        ...switch (_view) { 0 => const [_Training()], 1 => const [_Body()], _ => const [_History()] },
      ]);
}

class _Training extends ConsumerWidget {
  const _Training();
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final workouts = ref.watch(workoutsProvider).value ?? const <Workout>[];
    final today = ref.watch(todayProvider);
    if (workouts.isEmpty) {
      return Padding(
        padding: const EdgeInsets.only(top: Gap.l),
        child: Empty(icon: Icons.show_chart_rounded, title: 'Your charts start with one workout', body: 'Finish a session and your volume, muscles and best lifts appear here.',
            action: 'Go to Train', onAction: () => ref.read(tabProvider.notifier).go(1)),
      );
    }
    final days = ref.watch(activeDaysProvider);
    final monday = mondayOf(today);
    List<Workout> between(DateTime a, DateTime b) => [for (final w in workouts) if (!w.startedAt.isBefore(a) && w.startedAt.isBefore(b)) w];
    final weeks = [
      for (var i = 7; i >= 0; i--)
        Point(niceDay(addDays(monday, -7 * i)), between(addDays(monday, -7 * i), addDays(monday, -7 * i + 7)).fold(0, (a, w) => a + w.volume)),
    ];
    final sets = <String, double>{};
    for (final w in between(addDays(today, -27), addDays(today, 1))) {
      for (final e in w.items) {
        sets[e.group] = (sets[e.group] ?? 0) + e.sets.where((s) => s.done).length;
      }
    }
    final split = sets.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
    final bests = ref.watch(bestsProvider);
    final lifts = bests.entries.where((b) => b.value.max != null).toList()..sort((a, b) => b.value.max!.compareTo(a.value.max!));
    final library = ref.watch(libraryProvider).value;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      const SizedBox(height: Gap.l),
      TilePair(
        _stat(context, 0, Icons.local_fire_department_rounded, '${weekStreak(days, now: today)}', 'weeks in a row'),
        _stat(context, 1, Icons.calendar_month_rounded, '${between(DateTime(today.year, today.month), addDays(today, 1)).length}', 'workouts this month'),
      ),
      const SizedBox(height: Gap.m),
      _LevelCard(workouts.length),
      Pairs(children: [
      Section('Weight moved each week', children: [
        Panel(child: ColumnChart(points: weeks, name: 'Kilograms moved each week', labelEvery: 2, format: (v) => '${grouped(v)} kg', axis: (v) => v >= 1000 ? '${kg(v / 1000)}t' : '${v.round()}')),
      ]),
      Section('Sets per muscle, last 4 weeks', children: [
        Panel(child: BarList(points: [for (final s in split) Point(bodyParts[s.key] ?? s.key, s.value)], format: (v) => '${v.round()}')),
        if (_missing(sets) case final m when m.isNotEmpty)
          Padding(padding: const EdgeInsets.only(top: Gap.m), child: Text('Not trained lately: ${m.join(', ').toLowerCase()}.', style: context.t.bodySmall)),
      ]),
      Section('Best lifts', children: [
        if (lifts.isEmpty) Text('Log sets with weight, up to 12 reps, to see estimates here.', style: context.t.bodySmall),
        if (lifts.isNotEmpty)
          RowGroup(children: [
            for (final l in lifts.take(8))
              Row2(
                title: exerciseName(library, l.key),
                sub: '${kg(l.value.kg)} kg x ${l.value.reps} on ${niceDay(l.value.on)}',
                trailing: Text('${l.value.max!.round()} kg', style: context.t.titleMedium),
                onTap: library?.byId[l.key] == null ? null : () => push(context, ExerciseScreen(library!.byId[l.key]!)),
              ),
          ]),
        if (lifts.isNotEmpty) Padding(padding: const EdgeInsets.only(top: Gap.s), child: Text('The right-hand figure is an estimated one-rep max.', style: context.t.bodySmall)),
      ]),
      Section('Milestones', children: [_Milestones(workouts, days, today)]),
      ]),
    ]);
  }

  Widget _stat(BuildContext context, int i, IconData icon, String value, String label) {
    final c = context.c;
    return Tile(index: i, child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Icon(icon, color: c.dark ? c.yellow : c.onTile), const SizedBox(height: Gap.m), Figure(value, label, size: 50, color: c.onTile)]));
  }

  static List<String> _missing(Map<String, double> sets) =>
      [for (final g in const ['chest', 'back', 'shoulders', 'core', 'glutes', 'quads', 'hamstrings', 'calves']) if (!sets.containsKey(g)) bodyParts[g]!];
}

class _LevelCard extends ConsumerWidget {
  const _LevelCard(this.total);
  final int total;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = levelOf(ref.watch(pointsProvider)), c = context.c;
    return Panel(
      padding: const EdgeInsets.all(Gap.page),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(child: Text('Level ${l.level}', style: context.t.headlineSmall)),
          Text('$total workouts in total', style: context.t.bodySmall),
        ]),
        const SizedBox(height: Gap.m),
        Segments(parts: [l.into / pointsPerLevel], label: '${l.into} of $pointsPerLevel points', height: 10),
        const SizedBox(height: Gap.s),
        Text('${pointsPerLevel - l.into} points to the next level. A set is worth 5, a workout 50 and a new best 25.', style: context.t.bodySmall?.copyWith(color: c.muted)),
      ]),
    );
  }
}

class _Milestones extends StatelessWidget {
  const _Milestones(this.workouts, this.days, this.today);
  final List<Workout> workouts;
  final Set<String> days;
  final DateTime today;

  @override
  Widget build(BuildContext context) {
    final volume = workouts.fold<double>(0, (a, w) => a + w.volume), records = workouts.fold(0, (a, w) => a + w.records.length);
    final streak = weekStreak(days, now: today);
    final goals = <(String, num, num)>[
      ('First workout', workouts.length, 1), ('10 workouts', workouts.length, 10), ('50 workouts', workouts.length, 50), ('100 workouts', workouts.length, 100),
      ('4 week streak', streak, 4), ('12 week streak', streak, 12), ('10 personal bests', records, 10),
      ('10 tonnes moved', volume / 1000, 10), ('100 tonnes moved', volume / 1000, 100),
    ];
    final done = goals.where((g) => g.$2 >= g.$3).toList(), next = goals.where((g) => g.$2 < g.$3).take(3).toList();
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Wrap(spacing: Gap.s, runSpacing: Gap.s, children: [for (final g in done) Tag(g.$1, ink: context.c.green, fill: context.c.greenTint, icon: Icons.check_rounded)]),
      if (next.isNotEmpty) const SizedBox(height: Gap.l),
      for (final g in next)
        Padding(
          padding: const EdgeInsets.only(bottom: Gap.m),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [Expanded(child: Text(g.$1, style: context.t.labelMedium)), Text('${g.$2.floor()} of ${g.$3}', style: context.t.bodySmall)]),
            const SizedBox(height: 6),
            Meter(value: g.$2, of: g.$3, color: context.c.protein, label: '${g.$1}, ${g.$2.floor()} of ${g.$3}'),
          ]),
        ),
    ]);
  }
}

class _Body extends ConsumerWidget {
  const _Body();
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final body = ref.watch(bodyProvider).value ?? const <Doc>[];
    final weights = [for (final d in body) if (d.data.real('kg') > 0) Point(niceDay(parseDay(d.data.str('date'))!), d.data.real('kg'))];
    final profile = ref.watch(profileProvider);
    final goal = profile.real('goalKg');
    final latest = ref.watch(latestWeightProvider), cm = profile.real('heightCm');
    void log() => showSheet<void>(context, title: 'Log measurements', about: 'Fill in only what you measured today.', child: _BodyForm(body));
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      const SizedBox(height: Gap.xl),
      if (latest != null)
        FigureRow([
          Figure(kg(latest), 'Weight now', unit: 'kg', size: 44),
          if (weights.length > 1) Figure(_signed(weights.last.value - weights.first.value), 'Since ${weights.first.label}', unit: 'kg', size: 44),
          if (cm > 0) Figure(bmi(latest, cm).toStringAsFixed(1), 'BMI', size: 44),
        ]),
      const SizedBox(height: Gap.l),
      FilledButton.icon(onPressed: log, icon: const Icon(Icons.add_rounded), label: const Text('Log weight or measurements')),
      if (weights.length > 1)
        Section('Weight', children: [Panel(child: TrendChart(points: weights, name: 'Body weight', goal: goal > 0 ? goal : null, format: (v) => '${v.toStringAsFixed(1)} kg'))]),
      if (weights.length < 2) Padding(padding: const EdgeInsets.only(top: Gap.l), child: Text('Log your weight on two different days to see the trend.', style: context.t.bodySmall)),
      Section('Measurements', children: [
        RowGroup(children: [
          for (final m in const {'waist': 'Waist', 'chest': 'Chest', 'arm': 'Upper arm'}.entries)
            Builder(builder: (context) {
              final v = [for (final d in body) if (d.data.real(m.key) > 0) d.data.real(m.key)];
              return Row2(title: m.value, sub: v.length > 1 ? '${_signed(v.last - v.first)} cm since you started' : v.isEmpty ? 'Not measured yet' : 'First measurement',
                  trailing: v.isEmpty ? null : Text('${kg(v.last)} cm', style: context.t.titleMedium));
            }),
        ]),
      ]),
      Section('Progress photos', children: [
        if (kIsWeb)
          Text('Photos are available in the phone app. They stay on that phone.', style: context.t.bodySmall)
        else
          RowGroup(children: [Row2(leading: const Icon(Icons.photo_camera_outlined), title: 'Your photos', sub: 'Kept on this phone. Nobody else can see them.', onTap: () => push(context, const PhotosScreen()))]),
      ]),
    ]);
  }

  static String _signed(double v) => '${v > 0 ? '+' : ''}${v.toStringAsFixed(1)}';
}

class _BodyForm extends ConsumerStatefulWidget {
  const _BodyForm(this.body);
  final List<Doc> body;
  @override
  ConsumerState<_BodyForm> createState() => _BodyFormState();
}

class _BodyFormState extends ConsumerState<_BodyForm> {
  static const _fields = {'kg': ('Weight', 'kg', 25, 350), 'waist': ('Waist', 'cm', 40, 250), 'chest': ('Chest', 'cm', 40, 250), 'arm': ('Upper arm', 'cm', 10, 90)};
  final _form = GlobalKey<FormState>();
  final _text = {for (final k in _fields.keys) k: TextEditingController()};

  @override
  void dispose() {
    for (final t in _text.values) {
      t.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Form(
        key: _form,
        child: Column(children: [
          for (final f in _fields.entries)
            Field(f.value.$1, _text[f.key]!, number: true, decimal: true, suffix: f.value.$2,
                hint: switch (widget.body.lastWhereOrNull((d) => d.data.real(f.key) > 0)) { final d? => 'Last: ${kg(d.data.real(f.key))}', _ => null },
                validate: (s) => double.parse(s) < f.value.$3 || double.parse(s) > f.value.$4 ? 'Enter a value from ${f.value.$3} to ${f.value.$4}' : null),
          BusyButton('Save', () async {
            if (!_form.currentState!.validate()) return;
            final v = {for (final t in _text.entries) t.key: ?double.tryParse(t.value.text.trim())};
            if (v.isEmpty) return say(context, 'Fill in at least one measurement.');
            if (await attempt(context, () => ref.read(myActionsProvider).logBody(dayKey(ref.read(todayProvider)), v), done: 'Saved') && context.mounted) Navigator.pop(context);
          }),
        ]),
      );
}

class _History extends ConsumerStatefulWidget {
  const _History();
  @override
  ConsumerState<_History> createState() => _HistoryState();
}

class _HistoryState extends ConsumerState<_History> {
  int _back = 0;

  @override
  Widget build(BuildContext context) {
    final today = ref.watch(todayProvider);
    final month = addMonths(DateTime(today.year, today.month), -_back);
    final days = ref.watch(activeDaysProvider);
    final end = addMonths(month, 1);
    final here = [for (final w in ref.watch(workoutsProvider).value ?? const <Workout>[]) if (!w.startedAt.isBefore(month) && w.startedAt.isBefore(end)) w];
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      const SizedBox(height: Gap.l),
      Row(children: [
        IconButton(tooltip: 'Month before', onPressed: () => setState(() => _back++), icon: const Icon(Icons.chevron_left_rounded)),
        Expanded(child: Text('${niceDate(month).split(' ').skip(1).join(' ')}, ${days.where((d) => d.startsWith(dayKey(month).substring(0, 7))).length} days', textAlign: TextAlign.center, style: context.t.titleMedium)),
        IconButton(tooltip: 'Month after', onPressed: _back == 0 ? null : () => setState(() => _back--), icon: const Icon(Icons.chevron_right_rounded)),
      ]),
      const SizedBox(height: Gap.s),
      _MonthGrid(month: month, days: days, today: today),
      const SizedBox(height: Gap.xl),
      if (here.isEmpty)
        Text('No workouts logged in this month.', style: context.t.bodySmall)
      else
        RowGroup(children: [
          for (final w in here)
            Row2(
              title: w.name,
              sub: [
                '${niceWeekday(w.startedAt).substring(0, 3)} ${niceDay(w.startedAt)}', '${w.minutes} min',
                if (w.kind == 'cardio') ...[if (w.km > 0) '${kg(w.km)} km'] else '${w.doneSets} sets',
              ].join(', '),
              trailing: w.records.isEmpty ? null : Tag(w.records.length == 1 ? 'New best' : '${w.records.length} bests', ink: context.c.yellowInk, fill: context.c.yellowTint),
              onTap: () => push(context, WorkoutDetail(w)),
            ),
        ]),
    ]);
  }
}

class _MonthGrid extends StatelessWidget {
  const _MonthGrid({required this.month, required this.days, required this.today});
  final DateTime month, today;
  final Set<String> days;

  @override
  Widget build(BuildContext context) {
    final c = context.c, count = DateTime(month.year, month.month + 1, 0).day, lead = month.weekday - 1;
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 460),
        child: Column(children: [
          Row(children: [for (final d in weekdayNames) Expanded(child: ExcludeSemantics(child: Text(d.substring(0, 1), textAlign: TextAlign.center, style: context.t.labelMedium?.copyWith(color: c.muted))))]),
          for (var row = 0; row < ((lead + count) / 7).ceil(); row++)
            Row(children: [
              for (var col = 0; col < 7; col++)
                Expanded(
                  child: AspectRatio(
                    aspectRatio: 1.1,
                    child: Builder(builder: (context) {
                      final n = row * 7 + col - lead + 1;
                      if (n < 1 || n > count) return const SizedBox();
                      final d = DateTime(month.year, month.month, n), on = days.contains(dayKey(d)), now = daysBetween(d, today) == 0;
                      return Semantics(
                        label: '${niceDay(d)}${on ? ', trained' : ''}',
                        excludeSemantics: true,
                        child: Container(
                          margin: const EdgeInsets.all(3),
                          alignment: Alignment.center,
                          decoration: BoxDecoration(shape: BoxShape.circle, color: on ? c.fill : null, border: now && !on ? Border.all(color: c.ink, width: 2) : null),
                          child: FittedBox(child: Text('$n', style: context.t.labelMedium?.copyWith(color: on ? Colors.white : c.ink))),
                        ),
                      );
                    }),
                  ),
                ),
            ]),
        ]),
      ),
    );
  }
}

class WorkoutDetail extends ConsumerWidget {
  const WorkoutDetail(this.workout, {this.mine = true, super.key});
  final Workout workout;
  final bool mine;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final w = workout;
    return Scaffold(
      appBar: AppBar(actions: [
        if (mine)
          IconButton(
            tooltip: 'Delete workout',
            icon: const Icon(Icons.delete_outline_rounded),
            onPressed: () async {
              if (!await confirm(context, title: 'Delete this workout?', body: 'It is removed from your history and charts.', action: 'Delete') || !context.mounted) return;
              if (await attempt(context, () => ref.read(myActionsProvider).delete('workouts', w.id), done: 'Workout deleted') && context.mounted) Navigator.pop(context);
            },
          ),
      ]),
      body: PageList(children: [
        Text(w.name, style: context.t.headlineLarge),
        Text('${niceWeekday(w.startedAt)}, ${niceDate(w.startedAt)} at ${niceTime(w.startedAt)}', style: context.t.bodySmall),
        const SizedBox(height: Gap.l),
        FigureRow([
          Figure('${w.minutes}', 'Minutes'),
          if (w.km > 0) Figure(kg(w.km), 'Distance', unit: 'km'),
          if (w.doneSets > 0) Figure('${w.doneSets}', 'Sets'),
          if (w.volume > 0) Figure('${w.volume.round()}', 'Moved', unit: 'kg'),
        ]),
        if (w.records.isNotEmpty) Padding(padding: const EdgeInsets.only(top: Gap.l), child: Text('New best: ${w.records.join(', ')}', style: context.t.titleSmall?.copyWith(color: context.c.yellowInk))),
        for (final e in w.items)
          Section(e.name, children: [
            for (var i = 0; i < e.sets.length; i++)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(children: [
                  SizedBox(width: 64, child: Text('Set ${i + 1}', style: context.t.bodySmall)),
                  Text(e.sets[i].seconds > 0 ? '${e.sets[i].seconds} seconds' : e.sets[i].kg > 0 ? '${kg(e.sets[i].kg)} kg x ${e.sets[i].reps}' : '${e.sets[i].reps} reps', style: context.t.titleSmall),
                ]),
              ),
          ]),
      ]),
    );
  }
}
