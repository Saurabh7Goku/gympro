import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/dates.dart';
import '../../core/doc_store.dart';
import '../../data/actions.dart';
import '../../data/providers.dart';
import '../../models/models.dart';
import '../../theme/app_theme.dart';
import '../../ui/kit.dart';
import '../member/exercise_screens.dart';
import '../member/food_tab.dart';
import '../member/program_editor.dart';
import '../member/train_tab.dart';
import '../shared/gym_parts.dart';

class CoachingTab extends ConsumerWidget {
  const CoachingTab({this.back = false, super.key});
  /// Opened as a page of its own, so it needs a way back.
  final bool back;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final members = ref.watch(membersProvider).value ?? const <Member>[];
    final own = ref.watch(gymProgramsProvider).value ?? const <Program>[];
    final ready = ref.watch(allProgramsProvider).where((p) => p.builtIn);
    final diets = ref.watch(dietsProvider).value ?? const <DietPlan>[];
    final challenges = ref.watch(challengesProvider).value ?? const <Doc>[];
    final clips = ref.watch(clipLinksProvider).value?.length ?? 0;
    String following(String id) => switch (members.where((m) => m.programId == id || m.dietId == id).length) { 0 => 'Nobody assigned', 1 => '1 member', final n => '$n members' };
    return PageList(children: [
      if (back) Align(alignment: Alignment.centerLeft, child: Transform.translate(offset: const Offset(-12, 0), child: const BackButton())),
      const TabHeader('Coaching'),
      RowGroup(children: [
        Row2(leading: const Icon(Icons.fitness_center_rounded), title: 'Exercise library', sub: clips == 0 ? 'Add your own video link to any exercise' : '$clips ${clips == 1 ? 'exercise has' : 'exercises have'} your own video', onTap: () => push(context, const ExerciseBrowser())),
      ]),
      Section('Your programs', action: 'Write one', onAction: () => push(context, const ProgramEditor(forGym: true)), children: [
        if (own.isEmpty) Text('Write a program, then assign it from a member\'s page.', style: context.t.bodySmall),
        if (own.isNotEmpty)
          RowGroup(children: [
            for (final p in own)
              Row2(title: p.name, sub: '${p.days.length} ${p.days.length == 1 ? 'day' : 'days'}. ${following(p.id)}', onTap: () => push(context, ProgramScreen(p)), trailing: IconButton(
                tooltip: 'Delete ${p.name}',
                icon: const Icon(Icons.delete_outline_rounded),
                onPressed: () async {
                  if (await confirm(context, title: 'Delete ${p.name}?', body: 'Members on it will need a new program.', action: 'Delete') && context.mounted) await attempt(context, () => ref.read(gymActionsProvider).delete('programs', p.id), done: 'Program deleted');
                },
              )),
          ]),
      ]),
      Section('Ready-made programs', children: [
        RowGroup(children: [for (final p in ready) Row2(title: p.name, sub: '${p.days.length} days, ${p.level.toLowerCase()}. ${following(p.id)}', onTap: () => push(context, ProgramScreen(p)))]),
      ]),
      Section('Diet plans', action: 'Write one', onAction: () => push(context, const DietEditor()), children: [
        if (diets.isEmpty) Text('Set calories, protein and meals. Members see their plan on the Food tab.', style: context.t.bodySmall),
        if (diets.isNotEmpty) RowGroup(children: [for (final d in diets) Row2(title: d.name, sub: '${d.kcal} calories, ${d.protein} g protein. ${following(d.id)}', onTap: () => push(context, DietEditor(diet: d)))]),
      ]),
      Section('Challenges', action: 'Start one', onAction: () => _challenge(context, ref), children: [
        if (challenges.isEmpty) Text('Members are ranked as they check in and log workouts.', style: context.t.bodySmall),
        if (challenges.isNotEmpty)
          RowGroup(children: [
            for (final c in challenges)
              Row2(title: c.data.str('title'), sub: '${niceDay(parseDay(c.data.str('startsOn'))!)} to ${niceDay(parseDay(c.data.str('endsOn'))!)}', onTap: () => push(context, _ChallengeScreen(c))),
          ]),
      ]),
    ]);
  }
}

class _ChallengeScreen extends ConsumerWidget {
  const _ChallengeScreen(this.c);
  final Doc c;
  @override
  Widget build(BuildContext context, WidgetRef ref) => Scaffold(
        appBar: AppBar(actions: [
          IconButton(tooltip: 'Delete challenge', icon: const Icon(Icons.delete_outline_rounded), onPressed: () async {
            if (!await confirm(context, title: 'Delete this challenge?', body: 'The leaderboard goes with it.', action: 'Delete') || !context.mounted) return;
            if (await attempt(context, () => ref.read(gymActionsProvider).delete('challenges', c.id), done: 'Challenge deleted') && context.mounted) Navigator.pop(context);
          }),
        ]),
        body: PageList(children: [
          Text(c.data.str('title'), style: context.t.headlineLarge),
          Text('Target: ${c.data.whole('target')} ${challengeMetrics[c.data.str('metric')]?.toLowerCase() ?? ''}', style: context.t.bodyLarge),
          const SizedBox(height: Gap.s),
          Leaderboard(c),
        ]),
      );
}

Future<void> _challenge(BuildContext context, WidgetRef ref) async {
  final title = TextEditingController(), target = TextEditingController(text: '12');
  final form = GlobalKey<FormState>();
  final today = ref.read(todayProvider);
  var metric = 'visits';
  var range = DateTimeRange(start: today, end: addDays(today, 29));
  await showSheet<void>(context, title: 'Start a challenge', child: StatefulBuilder(builder: (context, rebuild) => Form(
        key: form,
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Field('Title', title, required: true, hint: 'Show up 12 times in December'),
          Choice<String>(label: 'Count', options: challengeMetrics, value: metric, onChanged: (v) => rebuild(() => metric = v)),
          Field('Target', target, number: true, required: true, validate: (s) => int.parse(s) < 1 ? 'At least 1' : null),
          OutlinedButton.icon(
            icon: const Icon(Icons.event_outlined),
            label: Text('${niceDay(range.start)} to ${niceDay(range.end)}'),
            onPressed: () async {
              final r = await showDateRangePicker(context: context, initialDateRange: range, firstDate: addDays(today, -31), lastDate: addDays(today, 365));
              if (r != null) rebuild(() => range = r);
            },
          ),
          const SizedBox(height: Gap.l),
          BusyButton('Start challenge', () async {
            if (form.currentState!.validate() &&
                await attempt(context, () => ref.read(gymActionsProvider).save('challenges', null, {'title': title.text.trim(), 'metric': metric, 'target': int.parse(target.text), 'startsOn': dayKey(range.start), 'endsOn': dayKey(range.end)}), done: 'Challenge started') &&
                context.mounted) Navigator.pop(context);
          }),
        ]),
      )));
}

class DietEditor extends ConsumerStatefulWidget {
  const DietEditor({this.diet, super.key});
  final DietPlan? diet;
  @override
  ConsumerState<DietEditor> createState() => _DietEditorState();
}

class _DietEditorState extends ConsumerState<DietEditor> {
  final _form = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.diet?.name), _about = TextEditingController(text: widget.diet?.about);
  late final _kcal = TextEditingController(text: widget.diet == null ? '' : '${widget.diet!.kcal}'), _protein = TextEditingController(text: widget.diet == null ? '' : '${widget.diet!.protein}');
  late final List<({TextEditingController name, TextEditingController time, TextEditingController items})> _meals = [
    for (final m in widget.diet?.meals ?? [for (final n in mealNames) {'name': n}])
      (name: TextEditingController(text: m['name'] as String?), time: TextEditingController(text: m['time'] as String?), items: TextEditingController(text: m['items'] as String?)),
  ];

  @override
  void dispose() {
    for (final t in [_name, _about, _kcal, _protein, for (final m in _meals) ...[m.name, m.time, m.items]]) {
      t.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    final ok = await attempt(context, () => ref.read(gymActionsProvider).save('diets', widget.diet?.id, {
          'name': _name.text.trim(), 'about': _about.text.trim(), 'kcal': int.parse(_kcal.text), 'protein': int.parse(_protein.text),
          'meals': [for (final m in _meals) if (m.items.text.trim().isNotEmpty) {'name': m.name.text.trim(), 'time': m.time.text.trim(), 'items': m.items.text.trim()}],
        }), done: 'Diet plan saved');
    if (ok && mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(actions: [
          if (widget.diet != null)
            IconButton(tooltip: 'Delete diet plan', icon: const Icon(Icons.delete_outline_rounded), onPressed: () async {
              if (!await confirm(context, title: 'Delete this diet plan?', body: 'Members on it go back to their own targets.', action: 'Delete') || !context.mounted) return;
              if (await attempt(context, () => ref.read(gymActionsProvider).delete('diets', widget.diet!.id), done: 'Diet plan deleted') && context.mounted) Navigator.pop(context);
            }),
        ]),
        bottomNavigationBar: BottomAction(BusyButton('Save diet plan', _save)),
        body: Form(
          key: _form,
          child: PageList(children: [
            Text(widget.diet == null ? 'New diet plan' : 'Edit diet plan', style: context.t.headlineLarge),
            const SizedBox(height: Gap.l),
            Field('Name', _name, required: true, hint: 'Fat loss, vegetarian'),
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Expanded(child: Field('Calories a day', _kcal, number: true, required: true, validate: (s) => int.parse(s) < 1200 || int.parse(s) > 6000 ? 'From 1200 to 6000' : null)),
              const SizedBox(width: Gap.m),
              Expanded(child: Field('Protein a day', _protein, number: true, required: true, suffix: 'g', validate: (s) => int.parse(s) < 20 || int.parse(s) > 400 ? 'From 20 to 400' : null)),
            ]),
            Field('Advice', _about, lines: 4, hint: 'Optional'),
            for (var i = 0; i < _meals.length; i++)
              Section('Meal ${i + 1}', top: Gap.s, children: [
                Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Expanded(flex: 3, child: Field('Name', _meals[i].name)),
                  const SizedBox(width: Gap.m),
                  Expanded(flex: 2, child: Field('Time', _meals[i].time, hint: '8:00 am', caps: TextCapitalization.none)),
                ]),
                Field('What to eat', _meals[i].items, lines: 4, hint: 'Leave empty to skip this meal'),
              ]),
            OutlinedButton(onPressed: () => setState(() => _meals.add((name: TextEditingController(), time: TextEditingController(), items: TextEditingController()))), child: const Text('Add meal')),
          ]),
        ),
      );
}
