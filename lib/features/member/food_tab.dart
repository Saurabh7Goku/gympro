import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/dates.dart';
import '../../core/doc_store.dart';
import '../../data/actions.dart';
import '../../data/foods.dart';
import '../../data/providers.dart';
import '../../models/models.dart';
import '../../theme/app_theme.dart';
import '../../ui/charts.dart';
import '../../ui/kit.dart';
import '../../ui/look.dart';
import 'profile_screen.dart';
import 'workout_screen.dart';
import '../../web/parts.dart';

const mealNames = ['Breakfast', 'Lunch', 'Snacks', 'Dinner'];

class FoodTab extends ConsumerStatefulWidget {
  const FoodTab({super.key});
  @override
  ConsumerState<FoodTab> createState() => _FoodTabState();
}

class _FoodTabState extends ConsumerState<FoodTab> {
  int _back = 0;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final onBand = BandScope.maybeOf(context) == null ? null : context.c.plate.on;
    final today = ref.watch(todayProvider), date = addDays(today, -_back), day = dayKey(date);
    final entries = ref.watch(foodDayProvider(day)).value ?? const <FoodEntry>[];
    final target = ref.watch(targetsProvider);
    final t = target.targets;
    final diet = ref.watch(myDietProvider);
    final me = ref.read(myActionsProvider);
    double sum(double Function(FoodEntry) f) => entries.fold(0, (a, e) => a + f(e));
    final kcal = sum((e) => e.kcal).round(), left = t.kcal - kcal;
    final water = ref.watch(dayLogProvider(day)).value?.whole('waterMl') ?? 0;
    return PageList(
      side: [
      Section('Water', children: [
        Panel(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Expanded(child: Text('${(water / 1000).toStringAsFixed(2)} of ${t.waterMl / 1000} litres', style: context.t.titleMedium)),
              if (water > 0) TextButton(onPressed: () => me.addWater(day, -250), child: const Text('Undo 250 ml')),
            ]),
            const SizedBox(height: Gap.s),
            Meter(value: water, of: t.waterMl, color: context.c.fat, height: 14, label: '$water of ${t.waterMl} millilitres'),
            const SizedBox(height: Gap.m),
            Row(children: [
              for (final ml in const [250, 500, 750]) ...[
                if (ml > 250) const SizedBox(width: Gap.s),
                Expanded(
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 4)),
                    onPressed: () => me.addWater(day, ml),
                    child: FittedBox(child: Text('+ $ml ml', semanticsLabel: 'Add $ml millilitres')),
                  ),
                ),
              ],
            ]),
          ]),
        ),
      ]),
      if (diet != null)
        Section('Your diet plan', children: [
          RowGroup(children: [Row2(title: diet.name, sub: '${diet.kcal} calories, ${diet.protein} g protein, from your gym', onTap: () => push(context, DietScreen(diet)))]),
        ]),
      const _Week(),
      const SizedBox(height: Gap.xl),
      Text('Food values are estimates for a typical serving. For a medical condition or pregnancy, follow your doctor or dietitian.', style: context.t.bodySmall),
      ],
      children: [
      const TabHeader('Food'),
      Row(children: [
        IconButton(tooltip: 'Day before', color: onBand, onPressed: () => setState(() => _back++), icon: const Icon(Icons.chevron_left_rounded)),
        Expanded(child: Text(relativeDay(date, today), textAlign: TextAlign.center, style: context.t.titleMedium?.copyWith(color: onBand))),
        IconButton(tooltip: 'Day after', color: onBand, disabledColor: onBand?.withValues(alpha: .45), onPressed: _back == 0 ? null : () => setState(() => _back--), icon: const Icon(Icons.chevron_right_rounded)),
      ]),
      const SizedBox(height: Gap.s),
      HeroBlock(
        photo: 'core',
        child: Row(children: [
          Expanded(child: Figure(grouped(left.abs()), left >= 0 ? 'calories left of ${grouped(t.kcal)}' : 'calories over your ${grouped(t.kcal)} target', size: 60, color: c.onHero)),
          const SizedBox(width: Gap.l),
          Semantics(
            label: '$kcal of ${t.kcal} calories eaten',
            excludeSemantics: true,
            child: Gauge(
              value: t.kcal == 0 ? 0 : kcal / t.kcal, width: 112, color: c.pop, track: c.onHero.withValues(alpha: .25),
              child: Text('${t.kcal == 0 ? 0 : (kcal * 100 / t.kcal).round()}%', textScaler: TextScaler.noScaling, style: context.t.titleMedium?.copyWith(color: c.onHero)),
            ),
          ),
        ]),
      ),
      const SizedBox(height: Gap.m),
      Panel(
        padding: const EdgeInsets.fromLTRB(Gap.page, Gap.page, Gap.page, 6),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          _macro(context, 'Protein', sum((e) => e.protein), t.protein, c.protein),
          _macro(context, 'Carbs', sum((e) => e.carbs), t.carbs, c.carbs),
          _macro(context, 'Fat', sum((e) => e.fat), t.fat, c.fat),
          if (!target.personal)
            Padding(
              padding: const EdgeInsets.only(top: Gap.s),
              child: Row(children: [
                Expanded(child: Text('These are general targets. Add your height and weight to get your own.', style: context.t.bodySmall)),
                TextButton(onPressed: () => push(context, const ProfileScreen()), child: const Text('Set up')),
              ]),
            ),
        ]),
      ),
      for (final m in mealNames) _Meal(m, [for (final e in entries) if (e.meal == m) e], day),
    ]);
  }

  Widget _macro(BuildContext context, String name, double v, int of, Color color) => Padding(
        padding: const EdgeInsets.only(bottom: Gap.m),
        child: Row(children: [
          SizedBox(width: context.scaled(72), child: Text(name, style: context.t.labelMedium)),
          Expanded(child: Meter(value: v, of: of, color: color, label: '$name, ${v.round()} of $of grams')),
          const SizedBox(width: Gap.m),
          SizedBox(width: context.scaled(88), child: Text('${v.round()} of $of g', textAlign: TextAlign.right, style: context.t.bodySmall)),
        ]),
      );
}

class _Meal extends ConsumerWidget {
  const _Meal(this.name, this.entries, this.day);
  final String name, day;
  final List<FoodEntry> entries;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final total = entries.fold<double>(0, (a, e) => a + e.kcal).round();
    return Section(name, action: 'Add food', onAction: () => push(context, AddFoodScreen(meal: name, day: day)), children: [
      if (entries.isEmpty)
        Text('Nothing logged.', style: context.t.bodySmall)
      else
        RowGroup(children: [
          for (final e in entries)
            Row2(
              title: e.name,
              sub: '${e.qty == 1 ? '' : '${kg(e.qty)} x '}${e.serving}',
              trailing: Text('${e.kcal.round()}', style: context.t.titleMedium),
              onTap: () => showSheet<void>(context, title: e.name, child: _Serving(
                food: e.data, qty: e.qty, meal: e.meal, button: 'Save changes',
                onSave: (qty, meal) => ref.read(myActionsProvider).save('meals', e.id, {'qty': qty, 'meal': meal}),
                onRemove: () => ref.read(myActionsProvider).delete('meals', e.id),
              )),
            ),
          Row2(title: 'Total', trailing: Text('$total', style: context.t.titleMedium)),
        ]),
    ]);
  }
}

class _Week extends ConsumerWidget {
  const _Week();
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final today = ref.watch(todayProvider);
    final all = ref.watch(foodRangeProvider).value ?? const <FoodEntry>[];
    if (all.isEmpty) return const SizedBox();
    final points = [
      for (var i = 6; i >= 0; i--)
        Point(weekdayNames[addDays(today, -i).weekday - 1].substring(0, 3), all.where((e) => e.date == dayKey(addDays(today, -i))).fold(0, (a, e) => a + e.kcal)),
    ];
    final logged = points.where((p) => p.value > 0);
    return Section('Last 7 days', children: [
      Panel(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Average on logged days: ${(logged.fold<double>(0, (a, p) => a + p.value) / logged.length).round()} calories', style: context.t.bodySmall),
          const SizedBox(height: Gap.m),
          ColumnChart(points: points, name: 'Calories each day', format: (v) => '${v.round()} cal', axis: (v) => '${v.round()}'),
        ]),
      ),
    ]);
  }
}

class AddFoodScreen extends ConsumerStatefulWidget {
  const AddFoodScreen({required this.meal, required this.day, super.key});
  final String meal, day;
  @override
  ConsumerState<AddFoodScreen> createState() => _AddFoodScreenState();
}

class _AddFoodScreenState extends ConsumerState<AddFoodScreen> {
  final _query = TextEditingController();
  bool _veg = false;

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  Future<void> _pick(Json food) async {
    await showSheet<void>(context, title: food.str('name'), child: _Serving(
      food: food, meal: widget.meal, button: 'Add to diary',
      onSave: (qty, meal) => ref.read(myActionsProvider).save('meals', null, {
        for (final k in const ['name', 'serving', 'kcal', 'p', 'c', 'f']) k: food[k], 'qty': qty, 'meal': meal, 'date': widget.day,
      }),
    ));
  }

  Future<void> _own() async {
    final made = await showSheet<Json>(context, title: 'Your own food', about: 'Copy the values from the packet, or from a recipe, for one serving.', child: _OwnFood(name: _query.text));
    if (made == null || !mounted) return;
    if (await attempt(context, () => ref.read(myActionsProvider).save('foods', null, made)) && mounted) await _pick(made);
  }

  @override
  Widget build(BuildContext context) {
    final words = _query.text.toLowerCase().split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();
    bool match(String s) => words.every(s.toLowerCase().contains);
    final own = [for (final d in ref.watch(myFoodsProvider).value ?? const <Doc>[]) if (match(d.data.str('name'))) d];
    final found = [for (final f in foods) if (match(f.name) && (!_veg || f.veg)) f];
    return Scaffold(
      appBar: AppBar(title: Text('Add to ${widget.meal.toLowerCase()}')),
      body: PageList(children: [
        TextField(controller: _query, onChanged: (_) => setState(() {}), decoration: const InputDecoration(hintText: 'Search foods', prefixIcon: Icon(Icons.search_rounded))),
        const SizedBox(height: Gap.s),
        Wrap(alignment: WrapAlignment.spaceBetween, crossAxisAlignment: WrapCrossAlignment.center, children: [
          FilterChip(label: Text('Vegetarian', style: TextStyle(color: _veg ? context.c.bg : context.c.ink)), selected: _veg, onSelected: (v) => setState(() => _veg = v)),
          TextButton.icon(onPressed: _own, icon: const Icon(Icons.add_rounded), label: const Text('Your own food')),
        ]),
        if (own.isNotEmpty)
          Section('Your foods', top: Gap.s, children: [
            RowGroup(children: [
              for (final d in own)
                Row2(
                  title: d.data.str('name'), sub: d.data.str('serving'), onTap: () => _pick(d.data),
                  trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                    Text('${d.data.whole('kcal')}', style: context.t.titleMedium),
                    IconButton(tooltip: 'Delete ${d.data.str('name')}', onPressed: () => attempt(context, () => ref.read(myActionsProvider).delete('foods', d.id), done: 'Food deleted'), icon: const Icon(Icons.close_rounded)),
                  ]),
                ),
            ]),
          ]),
        const SizedBox(height: Gap.l),
        if (found.isEmpty && own.isEmpty)
          Empty(icon: Icons.restaurant_rounded, title: 'Not in the list', body: 'Add it once and it stays in your foods.', action: 'Add your own food', onAction: _own)
        else if (found.isNotEmpty)
          RowGroup(children: [
            for (final f in found)
              Row2(title: f.name, sub: '${f.serving}, ${kg(f.p)} g protein', trailing: Text('${f.kcal.round()}', style: context.t.titleMedium),
                  onTap: () => _pick({'name': f.name, 'serving': f.serving, 'kcal': f.kcal, 'p': f.p, 'c': f.c, 'f': f.f})),
          ]),
      ]),
    );
  }
}

class _Serving extends StatefulWidget {
  const _Serving({required this.food, this.qty = 1, required this.meal, required this.button, required this.onSave, this.onRemove});
  final Json food;
  final double qty;
  final String meal, button;
  final Future<void> Function(double qty, String meal) onSave;
  final Future<void> Function()? onRemove;
  @override
  State<_Serving> createState() => _ServingState();
}

class _ServingState extends State<_Serving> {
  late double _qty = widget.qty;
  late String _meal = widget.meal;

  @override
  Widget build(BuildContext context) {
    String v(String k) => '${(widget.food.real(k) * _qty).round()}';
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Text('One serving is ${widget.food.str('serving', 'one portion')}', style: context.t.bodyMedium),
      const SizedBox(height: Gap.l),
      NumberStepper(label: 'Servings', value: _qty, step: .5, min: .25, max: 20, decimal: true, onChanged: (x) => setState(() => _qty = x)),
      FigureRow([Figure(v('kcal'), 'Calories', size: 30), Figure(v('p'), 'Protein', unit: 'g', size: 30), Figure(v('c'), 'Carbs', unit: 'g', size: 30), Figure(v('f'), 'Fat', unit: 'g', size: 30)]),
      const SizedBox(height: Gap.l),
      Choice<String>(label: 'Meal', options: {for (final m in mealNames) m: m}, value: _meal, onChanged: (m) => setState(() => _meal = m)),
      BusyButton(widget.button, () async {
        if (await attempt(context, () => widget.onSave(_qty, _meal)) && context.mounted) Navigator.pop(context);
      }),
      if (widget.onRemove != null)
        TextButton(
          onPressed: () async {
            if (await attempt(context, widget.onRemove!) && context.mounted) Navigator.pop(context);
          },
          child: const Text('Remove from diary'),
        ),
    ]);
  }
}

class _OwnFood extends StatefulWidget {
  const _OwnFood({required this.name});
  final String name;
  @override
  State<_OwnFood> createState() => _OwnFoodState();
}

class _OwnFoodState extends State<_OwnFood> {
  final _form = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.name);
  final _serving = TextEditingController(), _kcal = TextEditingController(), _p = TextEditingController(), _c = TextEditingController(), _f = TextEditingController();

  @override
  void dispose() {
    for (final t in [_name, _serving, _kcal, _p, _c, _f]) {
      t.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    double n(TextEditingController t) => double.tryParse(t.text) ?? 0;
    Widget pair(Widget a, Widget b) => Row(crossAxisAlignment: CrossAxisAlignment.start, children: [Expanded(child: a), const SizedBox(width: Gap.m), Expanded(child: b)]);
    return Form(
      key: _form,
      child: Column(children: [
        Field('Name', _name, required: true),
        pair(Field('Serving', _serving, required: true, hint: '1 scoop, 30 g'), Field('Calories', _kcal, number: true, decimal: true, required: true)),
        pair(Field('Protein', _p, number: true, decimal: true, suffix: 'g'), Field('Carbs', _c, number: true, decimal: true, suffix: 'g')),
        Field('Fat', _f, number: true, decimal: true, suffix: 'g'),
        BusyButton('Save food', () async {
          if (!_form.currentState!.validate()) return;
          Navigator.pop<Json>(context, {'name': _name.text.trim(), 'serving': _serving.text.trim(), 'kcal': n(_kcal), 'p': n(_p), 'c': n(_c), 'f': n(_f)});
        }),
      ]),
    );
  }
}

class DietScreen extends StatelessWidget {
  const DietScreen(this.diet, {super.key});
  final DietPlan diet;
  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(),
        body: PageList(children: [
          Text(diet.name, style: context.t.headlineLarge),
          const SizedBox(height: Gap.l),
          FigureRow([Figure('${diet.kcal}', 'Calories a day'), Figure('${diet.protein}', 'Protein a day', unit: 'g')]),
          if (diet.about.isNotEmpty) Padding(padding: const EdgeInsets.only(top: Gap.l), child: Text(diet.about, style: context.t.bodyLarge)),
          for (final m in diet.meals)
            Section(m.str('name'), children: [
              if (m.str('time').isNotEmpty) Text(m.str('time'), style: context.t.bodySmall),
              Text(m.str('items'), style: context.t.bodyLarge),
            ]),
        ]),
      );
}
