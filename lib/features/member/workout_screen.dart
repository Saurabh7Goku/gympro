import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import '../../core/dates.dart';
import '../../data/active_workout.dart';
import '../../data/coaching.dart';
import '../../data/exercise_library.dart';
import '../../data/providers.dart';
import '../../logic/fitness.dart';
import '../../models/models.dart';
import '../../theme/app_theme.dart';
import '../../ui/barbell.dart';
import '../../ui/kit.dart';
import '../../ui/look.dart';
import '../../ui/motion.dart';
import 'exercise_screens.dart';
import '../../web/parts.dart';

/// Logging a workout: one exercise on screen, its movement playing, and one
/// large button for each finished set.
class WorkoutScreen extends ConsumerStatefulWidget implements FullPage {
  const WorkoutScreen({super.key});
  @override
  ConsumerState<WorkoutScreen> createState() => _WorkoutScreenState();
}

class _WorkoutScreenState extends ConsumerState<WorkoutScreen> {
  Workout? _finished;
  /// The exercise on screen, and a set picked by hand instead of the next one.
  late int _at = _nextOpen(0);
  int? _set;

  @override
  void initState() {
    super.initState();
    unawaited(WakelockPlus.enable().catchError((Object _) {}));
  }

  @override
  void dispose() {
    unawaited(WakelockPlus.disable().catchError((Object _) {}));
    super.dispose();
  }


  int _nextOpen(int from) {
    final items = ref.read(activeWorkoutProvider)?.items ?? const <LoggedExercise>[];
    for (var n = 0; n < items.length; n++) {
      final i = (from + n) % items.length;
      if (items[i].sets.any((s) => !s.done)) return i;
    }
    return from.clamp(0, items.isEmpty ? 0 : items.length - 1);
  }

  void _show(int i) => setState(() {
        _at = i;
        _set = null;
      });

  Future<void> _add() async {
    final e = await push<Exercise>(context, const ExerciseBrowser(pick: true));
    if (e == null) return;
    ref.read(activeWorkoutProvider.notifier).addExercise(e);
    _show((ref.read(activeWorkoutProvider)?.items.length ?? 1) - 1);
  }

  Future<void> _finish(ActiveWorkout w) async {
    if (w.done == 0) return _discard();
    if (w.done < w.total && !await confirm(context, title: 'Finish now?', body: '${w.total - w.done} sets are not done. Only finished sets are saved.', action: 'Finish workout', danger: false)) return;
    if (!mounted) return;
    await attempt(context, () async {
      final out = await ref.read(activeWorkoutProvider.notifier).finish();
      if (mounted) setState(() => _finished = out);
    });
  }

  Future<void> _discard() async {
    if (!await confirm(context, title: 'Discard this workout?', body: 'Nothing from this session will be saved.', action: 'Discard') || !mounted) return;
    ref.read(activeWorkoutProvider.notifier).discard();
    Navigator.pop(context);
  }

  void _done(int i, int s) {
    HapticFeedback.mediumImpact();
    ref.read(activeWorkoutProvider.notifier).toggle(i, s);
    final w = ref.read(activeWorkoutProvider)!;
    _show(w.items[i].sets.every((x) => x.done) ? _nextOpen(i) : i);
  }

  Future<void> _list(ActiveWorkout w) => showSheet<void>(
        context,
        title: w.name,
        child: Builder(
          builder: (context) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            if (w.items.isNotEmpty)
              RowGroup(children: [
                for (var i = 0; i < w.items.length; i++)
                  Row2(
                    leading: ExerciseThumb(ref.read(libraryProvider).value?.byId[w.items[i].exerciseId], size: 48),
                    title: w.items[i].name,
                    sub: '${w.items[i].sets.where((s) => s.done).length} of ${w.items[i].sets.length} sets done',
                    trailing: w.items[i].sets.every((s) => s.done) ? Icon(Icons.check_circle_rounded, color: context.c.green, semanticLabel: 'Done') : null,
                    onTap: () {
                      Navigator.pop(context);
                      _show(i);
                    },
                  ),
              ]),
            const SizedBox(height: Gap.l),
            OutlinedButton.icon(
              onPressed: () {
                Navigator.pop(context);
                _add();
              },
              icon: const Icon(Icons.add_rounded),
              label: const Text('Add exercise'),
            ),
            const SizedBox(height: Gap.s),
            FilledButton(
              onPressed: () {
                Navigator.pop(context);
                _finish(w);
              },
              child: const Text('Finish workout'),
            ),
          ]),
        ),
      );

  Future<void> _option(String v, int at, LoggedExercise item) async {
    final active = ref.read(activeWorkoutProvider.notifier);
    switch (v) {
      case 'swap':
        final e = await push<Exercise>(context, ExerciseBrowser(pick: true, group: item.group));
        if (e != null) active.swap(at, e);
        if (mounted) _show(at);
      case 'remove':
        active.removeExercise(at);
        _show(_nextOpen(0));
      case 'discard':
        await _discard();
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_finished != null) return _Summary(_finished!);
    final w = ref.watch(activeWorkoutProvider), c = context.c;
    if (w == null) return Scaffold(appBar: AppBar(), body: const PageList(children: [Empty(icon: Icons.fitness_center_rounded, title: 'No workout open', body: 'Start one from Home or Train.')]));
    if (w.items.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: _Elapsed(w.startedAt), actions: [TextButton(onPressed: _discard, child: const Text('Discard'))]),
        body: PageList(children: [Empty(icon: Icons.fitness_center_rounded, title: 'What are you doing first?', body: 'Pick an exercise, log its sets, then add the next one.', action: 'Add exercise', onAction: _add)]),
      );
    }
    final at = _at.clamp(0, w.items.length - 1), item = w.items[at];
    final exercise = ref.watch(libraryProvider).value?.byId[item.exerciseId];
    final open = item.sets.indexWhere((s) => !s.done);
    final s = (_set ?? (open < 0 ? item.sets.length - 1 : open)).clamp(0, item.sets.length - 1), set = item.sets[s];
    final active = ref.read(activeWorkoutProvider.notifier);
    final last = active.lastTime(item.exerciseId);
    final timed = item.sets.any((s) => s.seconds > 0) || (exercise?.timed ?? false), barbell = exercise?.equipment == 'Barbell';
    final size = MediaQuery.sizeOf(context), finished = w.done == w.total, next = _nextOpen(at);

    final Widget action;
    if (set.done && _set != null) {
      action = Row(children: [
        Expanded(child: OutlinedButton(onPressed: () { active.toggle(at, s); active.endRest(); _show(at); }, child: const Text('Not done'))),
        const SizedBox(width: Gap.m),
        Expanded(child: FilledButton(onPressed: () => _show(at), child: const Text('Keep it'))),
      ]);
    } else if (finished) {
      action = FilledButton(onPressed: () => _finish(w), child: const Text('Finish workout'));
    } else if (open < 0) {
      action = FilledButton(onPressed: () => _show(next), child: Text('Next, ${w.items[next].name}', maxLines: 1, overflow: TextOverflow.ellipsis));
    } else {
      action = FilledButton(onPressed: () => _done(at, s), child: Text('Finish set ${s + 1}'));
    }

    return Scaffold(
      bottomNavigationBar: w.restUntil != null
          ? _RestBar(until: w.restUntil!, total: w.restTotal, next: open < 0 ? w.items[next].name : 'Set ${open + 1} of ${item.name}')
          : BottomAction(action),
      body: _layout(context,
        below: exercise == null ? null : _Cues(exercise),
        stage: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 760),
            child: SizedBox(
              height: roomy(context) ? size.width.clamp(0, 1240) * .35 : (size.width * .66).clamp(200, (size.height * .32).clamp(200, 400)),
              child: exercise == null
                  ? ColoredBox(color: c.sunken)
                  : ExerciseMotion(
                      exercise, key: ValueKey(exercise.id),
                      leading: StageButton('Close and keep the workout open', icon: Icons.keyboard_arrow_down_rounded, onTap: () => Navigator.pop(context)),
                    ),
            ),
          ),
        ),
        children: [
          const SizedBox(height: Gap.m),
          Segments(
            parts: [for (final i in w.items) i.sets.isEmpty ? 0 : i.sets.where((s) => s.done).length / i.sets.length],
            label: '${w.done} of ${w.total} sets done', height: 8, on: c.dark ? c.fill : c.accent,
          ),
          Row(children: [
            Expanded(child: Text('Exercise ${at + 1} of ${w.items.length}', style: context.t.bodySmall)),
            Icon(Icons.timer_outlined, size: 18, color: c.muted),
            const SizedBox(width: 4),
            _Elapsed(w.startedAt),
            const SizedBox(width: Gap.s),
            IconButton(tooltip: 'All exercises and finish', onPressed: () => _list(w), icon: const Icon(Icons.format_list_bulleted_rounded)),
          ]),
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Expanded(child: Semantics(header: true, child: Text(item.name, style: context.display(item.name.length > 18 ? 28 : 36)))),
            PopupMenuButton<String>(
              tooltip: 'Options for ${item.name}',
              onSelected: (v) => _option(v, at, item),
              itemBuilder: (_) => const [PopupMenuItem(value: 'swap', child: Text('Swap exercise')), PopupMenuItem(value: 'remove', child: Text('Remove exercise')), PopupMenuItem(value: 'discard', child: Text('Discard workout'))],
            ),
          ]),
          Row(children: [
            Expanded(child: Text('${item.target.isEmpty ? '' : 'Aim for ${item.target}. '}${last == null || last.isEmpty ? 'First time on this one.' : 'Last time ${_text(last[s < last.length ? s : last.length - 1])}.'}', style: context.t.bodyMedium?.copyWith(color: c.muted))),
            if (exercise != null) TextButton(onPressed: () => push(context, ExerciseScreen(exercise)), child: const Text('How to')),
          ]),
          const SizedBox(height: Gap.s),
          SizedBox(
            height: context.scaled(50),
            child: ListView(scrollDirection: Axis.horizontal, clipBehavior: Clip.none, children: [
            for (var i = 0; i < item.sets.length; i++) Padding(padding: const EdgeInsets.only(right: 6), child: _SetChip(i, item.sets[i], text: _text(item.sets[i]), on: i == s, onTap: () => setState(() => _set = i))),
            IconButton.outlined(tooltip: 'Add a set', onPressed: () { active.addSet(at); _show(at); }, icon: const Icon(Icons.add_rounded)),
            const SizedBox(width: 6),
            if (item.sets.length > 1 && !item.sets.last.done) IconButton.outlined(tooltip: 'Remove the last set', onPressed: () { active.removeSet(at, item.sets.length - 1); _show(at); }, icon: const Icon(Icons.remove_rounded)),
          ])),
          const SizedBox(height: Gap.m),
          _Numbers(
            key: ValueKey('$at-$s'),
            children: [
              if (timed)
                NumberBox(label: 'Seconds', value: set.seconds.toDouble(), step: 5, max: 3600, onChanged: (v) => active.updateSet(at, s, set.copyWith(seconds: v.round())))
              else ...[
                NumberBox(label: 'Weight, kg', value: set.kg, step: 2.5, max: 600, decimal: true, onChanged: (v) => active.updateSet(at, s, set.copyWith(kg: v))),
                NumberBox(label: 'Reps', value: set.reps.toDouble(), step: 1, max: 200, onChanged: (v) => active.updateSet(at, s, set.copyWith(reps: v.round()))),
              ],
            ],
          ),
          if (barbell && set.kg >= 20) _Plates(set.kg),
        ],
      ),
    );
  }

  Widget _layout(BuildContext context, {required Widget stage, required List<Widget> children, Widget? below}) => roomy(context)
      ? PageList(side: children, children: [Padding(padding: const EdgeInsets.only(top: Gap.l), child: ClipRRect(borderRadius: BorderRadius.circular(Corner.hero), child: MediaQuery.removePadding(context: context, removeTop: true, child: stage))), ?below])
      : PageList(padding: const EdgeInsets.fromLTRB(Gap.page, 0, Gap.page, Gap.xl), hero: stage, children: children);

  static String _text(LoggedSet l) => l.seconds > 0 ? '${l.seconds} s' : l.kg > 0 ? '${kg(l.kg)} x ${l.reps}' : '${l.reps} reps';
}

class _Plates extends StatelessWidget {
  const _Plates(this.total);
  final double total;
  @override
  Widget build(BuildContext context) {
    final sides = platesPerSide(total);
    return Padding(
      padding: const EdgeInsets.only(top: Gap.l),
      child: Panel(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(sides.plates.isEmpty ? 'Just the 20 kg bar' : 'Each side of the 20 kg bar', style: context.t.titleSmall),
          if (sides.plates.isNotEmpty) ...[
            const SizedBox(height: Gap.s),
            PlateGuide(plates: sides.plates, height: 76),
            const SizedBox(height: Gap.s),
            Text('${sides.plates.map(kg).join(' + ')}${sides.left > 0 ? ', ${kg(sides.left)} kg short' : ''}', style: context.t.bodySmall),
          ],
        ]),
      ),
    );
  }
}

class _SetChip extends StatelessWidget {
  const _SetChip(this.at, this.set, {required this.text, required this.on, required this.onTap});
  final int at;
  final LoggedSet set;
  final String text;
  final bool on;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final (fill, ink) = set.done ? (c.greenTint, c.green) : on ? (c.dark ? Colors.white : c.ink, c.dark ? c.bg : Colors.white) : (c.surface, c.ink);
    return Semantics(
      button: true,
      selected: on,
      label: 'Set ${at + 1}, $text${set.done ? ', done' : ''}',
      excludeSemantics: true,
      onTap: onTap,
      child: Material(
        color: fill,
        shape: StadiumBorder(side: BorderSide(color: on && set.done ? c.green : c.dark || set.done || on ? fill : c.line, width: 2)),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                if (set.done) Padding(padding: const EdgeInsets.only(right: 4), child: Icon(Icons.check_rounded, size: 18, color: ink)),
                Text(on || set.done ? text : 'Set ${at + 1}', style: context.t.labelMedium?.copyWith(color: ink)),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}

class _Numbers extends StatelessWidget {
  const _Numbers({required this.children, super.key});
  final List<Widget> children;
  @override
  Widget build(BuildContext context) => Row(children: [
        for (var i = 0; i < children.length; i++) ...[if (i > 0) const SizedBox(width: Gap.m), Expanded(child: children[i])],
      ]);
}

/// A large value with minus and plus under it. Tap the value to type.
class NumberBox extends StatelessWidget {
  const NumberBox({required this.label, required this.value, required this.step, required this.max, this.decimal = false, required this.onChanged, super.key});
  final String label;
  final double value, step, max;
  final bool decimal;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.fromLTRB(Gap.m, Gap.l, Gap.m, Gap.m),
        decoration: BoxDecoration(color: context.c.surface, borderRadius: BorderRadius.circular(Corner.tile)),
        child: NumberStepper(label: label, value: value, step: step, max: max, decimal: decimal, onChanged: onChanged, stacked: true),
      );
}

class _Elapsed extends StatefulWidget {
  const _Elapsed(this.since);
  final DateTime since;
  @override
  State<_Elapsed> createState() => _ElapsedState();
}

class _ElapsedState extends State<_Elapsed> {
  late final Timer _tick = Timer.periodic(const Duration(seconds: 1), (_) => setState(() {}));
  @override
  void initState() {
    super.initState();
    _tick;
  }

  @override
  void dispose() {
    _tick.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      Text(clock(DateTime.now().difference(widget.since).inSeconds.clamp(0, 86399)), style: const TextStyle(fontFeatures: [FontFeature.tabularFigures()]));
}

/// Big plus and minus targets for sweaty hands, with typing as an option.
class NumberStepper extends StatefulWidget {
  const NumberStepper({required this.label, this.unit, required this.value, required this.step, required this.max, this.min = 0, this.decimal = false, required this.onChanged, this.stacked = false, super.key});
  /// Puts the buttons under the value, for two steppers side by side.
  final bool stacked;
  final String label;
  final String? unit;
  final double value, step, max, min;
  final bool decimal;
  final ValueChanged<double> onChanged;
  @override
  State<NumberStepper> createState() => _NumberStepperState();
}

class _NumberStepperState extends State<NumberStepper> {
  late final _text = TextEditingController(text: kg(widget.value));
  final _focus = FocusNode();

  @override
  void initState() {
    super.initState();
    _focus.addListener(() {
      if (_focus.hasFocus) _text.selection = TextSelection(baseOffset: 0, extentOffset: _text.text.length);
    });
  }

  @override
  void didUpdateWidget(NumberStepper old) {
    super.didUpdateWidget(old);
    if (widget.value != double.tryParse(_text.text)) _text.text = kg(widget.value);
  }

  @override
  void dispose() {
    _text.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _nudge(double by) {
    HapticFeedback.selectionClick();
    widget.onChanged((widget.value + by).clamp(widget.min, widget.max));
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    Widget button(bool more) {
      final b = IconButton.filled(
        tooltip: '${more ? 'More' : 'Less'} ${widget.label.split(',').first.toLowerCase()}',
        style: IconButton.styleFrom(minimumSize: const Size(56, 56), backgroundColor: c.dark ? c.sunken : c.accentTint, foregroundColor: c.ink, shape: const StadiumBorder()),
        onPressed: () => _nudge(more ? widget.step : -widget.step),
        icon: Icon(more ? Icons.add_rounded : Icons.remove_rounded, size: 26),
      );
      return widget.stacked ? Expanded(child: b) : b;
    }

    final field = Semantics(
      label: widget.label,
      child: TextField(
        controller: _text,
        focusNode: _focus,
        textAlign: TextAlign.center,
        keyboardType: TextInputType.numberWithOptions(decimal: widget.decimal),
        inputFormatters: [FilteringTextInputFormatter.allow(RegExp(widget.decimal ? r'[0-9.]' : r'[0-9]'))],
        style: context.display(widget.stacked ? 50 : 42),
        decoration: const InputDecoration(filled: false, isDense: true, border: InputBorder.none, enabledBorder: InputBorder.none, focusedBorder: InputBorder.none, contentPadding: EdgeInsets.zero),
        onChanged: (s) {
          final v = double.tryParse(s);
          if (v != null) widget.onChanged(v.clamp(widget.min, widget.max));
        },
      ),
    );
    final label = ExcludeSemantics(child: Text(widget.unit == null ? widget.label : '${widget.label}, ${widget.unit}', style: context.t.labelMedium));
    if (widget.stacked) {
      return Column(children: [label, const SizedBox(height: 6), field, const SizedBox(height: Gap.s), Row(children: [button(false), const SizedBox(width: Gap.s), button(true)])]);
    }
    return Padding(
      padding: const EdgeInsets.only(bottom: Gap.l),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [label, const SizedBox(height: 6), Row(children: [button(false), Expanded(child: field), button(true)])]),
    );
  }
}

class _RestBar extends ConsumerStatefulWidget {
  const _RestBar({required this.until, required this.total, required this.next});
  final String next;
  final DateTime until;
  final int total;
  @override
  ConsumerState<_RestBar> createState() => _RestBarState();
}

class _RestBarState extends ConsumerState<_RestBar> {
  late final Timer _tick;

  @override
  void initState() {
    super.initState();
    _tick = Timer.periodic(const Duration(milliseconds: 250), (_) {
      if (!mounted) return;
      if (!DateTime.now().isBefore(widget.until)) {
        HapticFeedback.heavyImpact();
        SystemSound.play(SystemSoundType.alert);
        ref.read(activeWorkoutProvider.notifier).endRest();
      } else {
        setState(() {});
      }
    });
  }

  @override
  void dispose() {
    _tick.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ms = widget.until.difference(DateTime.now()).inMilliseconds.clamp(0, 3600000), c = context.c;
    final active = ref.read(activeWorkoutProvider.notifier);
    return SystemBars(light: true, solid: true, child: Material(
      color: c.hero,
      borderRadius: BorderRadius.vertical(top: Radius.circular(Corner.hero)),
      clipBehavior: Clip.antiAlias,
      child: SafeArea(
        top: false,
        child: Center(
          heightFactor: 1,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 760),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(Gap.page, Gap.l, Gap.page, Gap.l),
              child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Row(children: [
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text('Rest', style: context.t.titleMedium?.copyWith(color: c.onHero)),
                      Text('Next, ${widget.next}', maxLines: 2, overflow: TextOverflow.ellipsis, style: context.t.bodySmall?.copyWith(color: c.onHero)),
                    ]),
                  ),
                  const SizedBox(width: Gap.m),
                  MediaQuery.withClampedTextScaling(maxScaleFactor: 1.2, child: Text(clock((ms / 1000).ceil()), style: context.display(62, color: c.onHero).copyWith(fontFeatures: const [FontFeature.tabularFigures()]))),
                ]),
                const SizedBox(height: Gap.m),
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(value: widget.total == 0 ? 0 : (ms / 1000 / widget.total).clamp(0, 1), minHeight: 8, color: c.pop, backgroundColor: c.onHero.withValues(alpha: .25)),
                ),
                const SizedBox(height: Gap.l),
                Row(children: [
                  Expanded(child: OutlinedButton(style: onHeroButton(context), onPressed: () => active.extendRest(30), child: const Text('Add 30 s'))),
                  const SizedBox(width: Gap.m),
                  Expanded(child: FilledButton(style: popButton(context), onPressed: active.endRest, child: const Text('Skip rest'))),
                ]),
              ]),
            ),
          ),
        ),
      ),
    ));
  }
}

class _Summary extends ConsumerWidget {
  const _Summary(this.w);
  final Workout w;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    const white = Colors.white;
    final c = context.c, level = levelOf(ref.watch(pointsProvider)), back = c.dark ? c.bg : c.heroDeep;
    final photo = coverFor(w.name, w.items.map((i) => i.group));
    return SystemBars(light: true, solid: true, child: Scaffold(
      backgroundColor: back,
      bottomNavigationBar: ColoredBox(color: back, child: BottomAction(FilledButton(style: photoButton(context), onPressed: () => Navigator.pop(context), child: const Text('Done')))),
      body: Stack(children: [
        Positioned(left: 0, right: 0, top: 0, height: 440, child: Cover(photo, fade: back, fadeFrom: .1, shade: true)),
        PageList(maxWidth: 520, children: [
          const SizedBox(height: 170),
          Text('${w.name}, done', style: context.display(w.name.length > 14 ? 46 : 60, color: white)),
          const SizedBox(height: Gap.s),
          Text('${pointsFor(w)} points earned', style: context.t.titleLarge?.copyWith(color: c.yellow)),
          const SizedBox(height: Gap.xl),
          FigureRow([
            Figure('${w.minutes}', w.minutes == 1 ? 'minute' : 'minutes', size: 44, color: white),
            Figure('${w.doneSets}', w.doneSets == 1 ? 'set' : 'sets', size: 44, color: white),
            if (w.volume > 0) Figure(grouped(w.volume), 'kilograms moved', size: 44, color: white),
          ]),
          if (w.records.isNotEmpty) ...[
            const SizedBox(height: Gap.xl),
            Text(w.records.length == 1 ? 'New personal best' : '${w.records.length} new personal bests', style: context.t.titleLarge?.copyWith(color: white)),
            for (final r in w.records)
              Padding(
                padding: const EdgeInsets.only(top: Gap.s),
                child: Row(children: [Icon(Icons.emoji_events_rounded, color: c.yellow, size: 22), const SizedBox(width: Gap.s), Expanded(child: Text(r, style: context.t.bodyLarge?.copyWith(color: white)))]),
              ),
          ],
          const SizedBox(height: Gap.xl),
          Text('Level ${level.level}. ${pointsPerLevel - level.into} points to level ${level.level + 1}.', style: context.t.titleSmall?.copyWith(color: white)),
          const SizedBox(height: Gap.s),
          Segments(parts: [level.into / pointsPerLevel], label: '${level.into} of $pointsPerLevel points', on: c.yellow, off: white.withValues(alpha: .25), height: 10),
        ]),
      ]),
    ));
  }
}

/// Form reminders under the video, where a computer screen has room for them.
class _Cues extends StatelessWidget {
  const _Cues(this.e);
  final Exercise e;
  @override
  Widget build(BuildContext context) {
    final notes = coaching[e.family] ?? coaching['general']!, c = context.c;
    return Section('Get it right', children: [
      Panel(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          for (final (icon, color, text) in [for (final s in notes.cues) (Icons.check_circle_rounded, c.green, s), (Icons.air_rounded, c.accent, notes.breathing)])
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [Icon(icon, color: color, size: 23), const SizedBox(width: Gap.m), Expanded(child: Text(text, style: context.t.bodyLarge))]),
            ),
        ]),
      ),
    ]);
  }
}
