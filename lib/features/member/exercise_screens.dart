import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/dates.dart';
import '../../data/actions.dart';
import '../../data/active_workout.dart';
import '../../data/coaching.dart';
import '../../data/exercise_library.dart';
import '../../data/providers.dart';
import '../../data/session.dart';
import '../../models/models.dart';
import '../../theme/app_theme.dart';
import '../../ui/charts.dart';
import '../../ui/kit.dart';
import '../../ui/look.dart';
import '../../ui/motion.dart';
import '../../web/gallery.dart';
import '../../web/parts.dart';

/// Browse and search the library. With [pick] set, tapping a row returns the
/// exercise to the screen that asked for it.
class ExerciseBrowser extends ConsumerStatefulWidget implements FullPage {
  const ExerciseBrowser({this.group, this.stretches = false, this.pick = false, super.key});
  final String? group;
  final bool stretches, pick;
  @override
  ConsumerState<ExerciseBrowser> createState() => _ExerciseBrowserState();
}

class _ExerciseBrowserState extends ConsumerState<ExerciseBrowser> {
  final _query = TextEditingController();
  late String? _group = widget.group;
  String? _equipment, _level;
  bool _clips = false;

  int get _filters => [_equipment, _level].whereType<String>().length + (_clips ? 1 : 0);

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  Future<void> _openFilters(ExerciseLibrary lib) => showSheet(context, title: 'Filter exercises', child: StatefulBuilder(builder: (context, rebuild) {
        void change(VoidCallback f) {
          setState(f);
          rebuild(() {});
        }

        return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Choice<String?>(label: 'Equipment', value: _equipment, onChanged: (v) => change(() => _equipment = v), options: {null: 'Any', for (final e in lib.equipment) e: e}),
          Choice<String?>(label: 'Level', value: _level, onChanged: (v) => change(() => _level = v), options: const {null: 'Any', 'beginner': 'Beginner', 'intermediate': 'Intermediate', 'expert': 'Expert'}),
          SwitchListTile(contentPadding: EdgeInsets.zero, title: const Text('Only with filmed video'), value: _clips, onChanged: (v) => change(() => _clips = v)),
          const SizedBox(height: Gap.m),
          FilledButton(onPressed: () => Navigator.pop(context), child: const Text('Show results')),
        ]);
      }));

  @override
  Widget build(BuildContext context) {
    final title = widget.pick ? 'Add exercise' : widget.stretches ? 'Stretches' : 'Exercises';
    return Scaffold(
      appBar: context.c.web && MediaQuery.sizeOf(context).width >= 760 ? null : AppBar(title: Text(title)),
      body: Live(ref.watch(libraryProvider), (lib) {
        final found = lib.find(query: _query.text, group: _group, equipment: _equipment, level: _level, clipsOnly: _clips,
            stretches: widget.stretches ? true : _query.text.trim().isEmpty && !widget.pick ? false : null);
        final search = TextField(
                  controller: _query,
                  onChanged: (_) => setState(() {}),
                  textInputAction: TextInputAction.search,
                  decoration: InputDecoration(
                    hintText: 'Search', prefixIcon: const Icon(Icons.search_rounded),
                    suffixIcon: _query.text.isEmpty ? null : IconButton(tooltip: 'Clear search', icon: const Icon(Icons.close_rounded), onPressed: () => setState(_query.clear)),
                  ),
                );
        final filters = Badge(
                isLabelVisible: _filters > 0,
                label: Text('$_filters'),
                child: IconButton.outlined(tooltip: 'Filters', onPressed: () => _openFilters(lib), icon: const Icon(Icons.tune_rounded)),
              );
        final parts = Choice<String?>(scroll: true, value: _group, onChanged: (g) => setState(() => _group = g), options: {null: 'All', ...bodyParts});
        final empty = PageList(children: [
                    Empty(icon: Icons.search_off_rounded, title: 'No exercises match', body: 'Try a shorter word or remove a filter.', action: 'Clear filters', onAction: () => setState(() {
                          _query.clear();
                          _group = _equipment = _level = null;
                          _clips = false;
                        })),
                  ]);
        if (context.c.web && MediaQuery.sizeOf(context).width >= 760) {
          return ExerciseGallery(
            title: title, plate: _group == null ? context.c.plate : plateOfPart(_group!), found: found, search: search, filters: filters, parts: parts, empty: empty,
            onOpen: (e) => widget.pick ? Navigator.pop(context, e) : push(context, ExerciseScreen(e)),
            onInfo: widget.pick ? (e) => push(context, ExerciseScreen(e)) : null,
          );
        }
        return Column(children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(Gap.page, 0, Gap.page, Gap.s),
            child: Row(children: [
              Expanded(
                child: search,
              ),
              const SizedBox(width: Gap.s),
              filters,
            ]),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: Gap.page),
            child: parts,
          ),
          Expanded(
            child: found.isEmpty
                ? empty
                : ListView.builder(
                    padding: const EdgeInsets.only(top: Gap.s, bottom: Gap.xxl),
                    itemCount: found.length,
                    itemBuilder: (context, i) => _ExerciseRow(found[i], onTap: () => widget.pick ? Navigator.pop(context, found[i]) : push(context, ExerciseScreen(found[i])),
                        onInfo: widget.pick ? () => push(context, ExerciseScreen(found[i])) : null),
                  ),
          ),
        ]);
      }),
    );
  }
}

class _ExerciseRow extends StatelessWidget {
  const _ExerciseRow(this.e, {required this.onTap, this.onInfo});
  final Exercise e;
  final VoidCallback onTap;
  final VoidCallback? onInfo;
  @override
  Widget build(BuildContext context) => InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: Gap.page, vertical: Gap.s),
          child: Row(children: [
            ExerciseThumb(e),
            const SizedBox(width: Gap.m),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(e.name, style: context.t.titleMedium),
                Text('${bodyParts[e.group]}, ${e.equipment.toLowerCase()}', style: context.t.bodySmall),
              ]),
            ),
            if (e.clip != null) Semantics(label: 'Has filmed video', child: Icon(Icons.videocam_rounded, color: context.c.accent)),
            if (onInfo != null) IconButton(tooltip: 'How to do ${e.name}', onPressed: onInfo, icon: const Icon(Icons.info_outline_rounded)),
          ]),
        ),
      );
}

class ExerciseScreen extends ConsumerWidget implements FullPage {
  const ExerciseScreen(this.exercise, {super.key});
  final Exercise exercise;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final e = exercise, c = context.c, notes = coaching[e.family] ?? coaching['general']!;
    final staff = ref.watch(sessionProvider).isStaff;
    final link = ref.watch(clipLinksProvider).value?[e.id];
    final best = ref.watch(bestsProvider)[e.id];
    final active = ref.watch(activeWorkoutProvider);
    final inWorkout = active?.items.any((i) => i.exerciseId == e.id) ?? false;
    final width = MediaQuery.sizeOf(context).width, height = MediaQuery.sizeOf(context).height;
    final parts = [bodyParts[e.group]!, for (final m in e.secondary.take(2)) m];
    final wide = roomy(context);
    final stage = Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 760),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              SizedBox(
                height: wide ? 420 : (width * .88).clamp(260, (height * .5).clamp(260, 460)),
                child: ExerciseMotion(e, fade: c.dark ? c.bg : c.hero, leading: StageButton('Back', icon: Icons.arrow_back_rounded, onTap: () => Navigator.maybePop(context))),
              ),
              _Steps(e, sub: '${sentence(parts)}. ${e.equipment == 'Bodyweight' ? 'No equipment' : e.equipment}. ${e.level[0].toUpperCase()}${e.level.substring(1)}.'),
            ]),
          ),
        );
    final details = [
          const SizedBox(height: Gap.l),
          if (active != null && !inWorkout && !staff)
            Padding(
              padding: const EdgeInsets.only(bottom: Gap.m),
              child: OutlinedButton.icon(
                onPressed: () {
                  ref.read(activeWorkoutProvider.notifier).addExercise(e);
                  say(context, '${e.name} added to ${active.name}');
                },
                icon: const Icon(Icons.add_rounded),
                label: const Text('Add to this workout'),
              ),
            ),
          if (link != null || staff)
            Padding(
              padding: const EdgeInsets.only(bottom: Gap.m),
              child: RowGroup(children: [
                if (link != null) Row2(leading: const IconTile(Icons.smart_display_rounded), title: 'Watch your gym\'s video', onTap: () => _open(context, link)),
                if (staff) Row2(leading: const IconTile(Icons.video_call_rounded, tone: 2), title: link == null ? 'Add your gym\'s video' : 'Change your gym\'s video', sub: 'Members see it on this exercise', onTap: () => _editLink(context, ref, link)),
              ]),
            ),
          Panel(
            child: Row(children: [
              Icon(Icons.air_rounded, color: c.dark ? c.yellow : c.accent),
              const SizedBox(width: Gap.m),
              Expanded(child: Text(notes.breathing, style: context.t.bodyLarge)),
            ]),
          ),
          Section('Get it right', children: [for (final s in notes.cues) _point(context, Icons.check_circle_rounded, c.green, s)]),
          Section('Common mistakes', children: [for (final s in notes.mistakes) _point(context, Icons.cancel_rounded, c.red, s)]),
          Section('Muscles worked', children: [
            Wrap(spacing: Gap.s, runSpacing: Gap.s, children: [
              for (final m in e.primary) _muscle(context, m, main: true),
              for (final m in e.secondary) _muscle(context, m, main: false),
            ]),
            const SizedBox(height: Gap.s),
            Text('Filled ones do most of the work.', style: context.t.bodySmall),
          ]),
          if (!staff) _History(e, best),
          Section('Similar exercises', children: [_Similar(e)]),
          const SizedBox(height: Gap.xl),
          Text('This is general guidance. Stop if something hurts, and ask a trainer to check your form.', style: context.t.bodySmall),
          if (e.clip != null) Padding(padding: const EdgeInsets.only(top: 6), child: Text('Video by Goulart on wger.de, CC BY-SA 4.0, trimmed and resized.', style: context.t.bodySmall)),
        ];
    return Scaffold(
      body: wide
          ? PageList(
              side: details,
              children: [Padding(padding: const EdgeInsets.only(top: Gap.l), child: ClipRRect(borderRadius: BorderRadius.circular(Corner.hero), child: MediaQuery.removePadding(context: context, removeTop: true, child: stage)))],
            )
          : PageList(hero: stage, children: details),
    );
  }

  Widget _muscle(BuildContext context, String name, {required bool main}) {
    final c = context.c;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
      decoration: ShapeDecoration(color: main ? c.fill : c.sunken, shape: const StadiumBorder()),
      child: Text('${name[0].toUpperCase()}${name.substring(1)}', style: context.t.labelMedium?.copyWith(color: main ? c.onFill : c.ink)),
    );
  }

  Widget _point(BuildContext context, IconData icon, Color color, String text) => Padding(
        padding: const EdgeInsets.only(bottom: Gap.m),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [Padding(padding: const EdgeInsets.only(top: 1), child: Icon(icon, color: color, size: 23)), const SizedBox(width: Gap.m), Expanded(child: Text(text, style: context.t.bodyLarge))]),
      );

  static Future<void> _open(BuildContext context, String link) async {
    final uri = Uri.tryParse(link);
    if (uri == null || uri.scheme != 'https' || !await launchUrl(uri, mode: LaunchMode.externalApplication)) {
      if (context.mounted) say(context, 'That video link does not open. Ask the gym to check it.');
    }
  }

  Future<void> _editLink(BuildContext context, WidgetRef ref, String? link) async {
    final url = TextEditingController(text: link);
    final form = GlobalKey<FormState>();
    final gym = ref.read(gymActionsProvider);
    await showSheet<void>(context, title: 'Your gym\'s video', about: 'Film it in your gym, upload it to YouTube as unlisted, and paste the link. Members see it on this exercise.',
        child: Form(
          key: form,
          child: Builder(builder: (context) => Column(children: [
                Field('Video link', url, required: true, keyboard: TextInputType.url, caps: TextCapitalization.none, hint: 'https://youtu.be/...',
                    validate: (s) => (Uri.tryParse(s)?.isScheme('https') ?? false) && Uri.parse(s).host.contains('.') ? null : 'Paste a full link starting with https://'),
                BusyButton('Save video', () async {
                  if (form.currentState!.validate() && await attempt(context, () => gym.save('clips', exercise.id, {'url': url.text.trim()}), done: 'Video saved') && context.mounted) Navigator.pop(context);
                }),
                if (link != null) TextButton(onPressed: () async {
                  if (await attempt(context, () => gym.delete('clips', exercise.id), done: 'Video removed') && context.mounted) Navigator.pop(context);
                }, child: const Text('Remove video')),
              ])),
        ));
  }
}

/// "Chest, shoulders and triceps"
String sentence(List<String> parts) => parts.length < 2 ? parts.join() : '${parts.take(parts.length - 1).join(', ')} and ${parts.last}';

/// The instructions one step at a time, with a switch to read them all.
class _Steps extends StatefulWidget {
  const _Steps(this.e, {required this.sub});
  final Exercise e;
  final String sub;
  @override
  State<_Steps> createState() => _StepsState();
}

class _StepsState extends State<_Steps> {
  int _at = 0;
  bool _all = false;

  void _go(int i) => setState(() => _at = i.clamp(0, widget.e.steps.length - 1));

  @override
  Widget build(BuildContext context) {
    final c = context.c, steps = widget.e.steps, last = _at == steps.length - 1;
    final ink = c.dark ? c.ink : c.onHero, quiet = c.dark ? c.muted : c.onHero;
    final long = steps.any((s) => s.length > 170);
    final text = context.t.bodyLarge?.copyWith(color: ink, fontSize: long ? 17 : 19, height: 1.42, fontWeight: FontWeight.w600);
    Widget step(int i) => Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          ConstrainedBox(
            constraints: BoxConstraints(minWidth: c.dark ? 58 : 54),
            child: MediaQuery.withClampedTextScaling(maxScaleFactor: 1.2, child: Text('${i + 1}', style: context.display(c.dark ? 78 : 56, color: c.dark ? c.accent : c.pop))),
          ),
          Expanded(child: Padding(padding: const EdgeInsets.only(top: 4), child: Text(steps[i], style: text))),
        ]);
    return Container(
      decoration: BoxDecoration(color: c.dark ? c.bg : c.hero, borderRadius: BorderRadius.vertical(bottom: Radius.circular(c.dark ? 0 : 30))),
      padding: const EdgeInsets.fromLTRB(Gap.page, Gap.m, Gap.page, 22),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Semantics(header: true, child: Text(widget.e.name, style: context.display(widget.e.name.length > 22 ? 32 : 40, color: ink))),
        const SizedBox(height: 4),
        Text(widget.sub, style: context.t.bodyMedium?.copyWith(color: quiet)),
        const SizedBox(height: 18),
        if (_all) ...[
          for (var i = 0; i < steps.length; i++) Padding(padding: const EdgeInsets.only(bottom: Gap.l), child: step(i)),
          OutlinedButton(style: c.dark ? null : onHeroButton(context), onPressed: () => setState(() => _all = false), child: const Text('One step at a time')),
        ] else ...[
          Segments(
            parts: [for (var i = 0; i < steps.length; i++) i <= _at ? 1 : 0], label: 'Step ${_at + 1} of ${steps.length}',
            on: Colors.white, off: c.dark ? c.line : Colors.white.withValues(alpha: .3),
          ),
          const SizedBox(height: 18),
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onHorizontalDragEnd: (d) => _go(_at + ((d.primaryVelocity ?? 0) < 0 ? 1 : -1)),
            // Sized to the longest step, so the buttons never move.
            child: Semantics(liveRegion: true, child: IndexedStack(index: _at, children: [for (var i = 0; i < steps.length; i++) step(i)])),
          ),
          const SizedBox(height: 18),
          if (steps.length > 1)
            Row(children: [
              Expanded(flex: 2, child: OutlinedButton(style: c.dark ? null : onHeroButton(context), onPressed: _at == 0 ? null : () => _go(_at - 1), child: const Text('Back'))),
              const SizedBox(width: Gap.m),
              Expanded(flex: 3, child: FilledButton(style: c.dark ? null : popButton(context), onPressed: () => last ? _go(0) : _go(_at + 1), child: Text(last ? 'From the start' : 'Next step'))),
            ]),
          if (steps.length > 1)
            Align(child: TextButton(style: TextButton.styleFrom(foregroundColor: quiet), onPressed: () => setState(() => _all = true), child: Text('Read all ${steps.length} steps'))),
        ],
      ]),
    );
  }
}

class _History extends ConsumerWidget {
  const _History(this.e, this.best);
  final Exercise e;
  final Best? best;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final points = <Point>[];
    for (final w in (ref.watch(workoutsProvider).value ?? const <Workout>[]).reversed) {
      for (final i in w.items.where((i) => i.exerciseId == e.id)) {
        final top = i.sets.fold<double>(0, (a, s) => s.done && s.kg > a ? s.kg : a);
        if (top > 0) points.add(Point(niceDay(w.startedAt), top));
      }
    }
    final b = best;
    if (b == null) return const SizedBox();
    return Section('Your history', children: [
      Panel(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          FigureRow([
            Figure(b.kg > 0 ? kg(b.kg) : '${b.reps}', b.kg > 0 ? 'Best set, ${b.reps} reps' : 'Most reps', unit: b.kg > 0 ? 'kg' : null),
            if (b.max != null) Figure(kg(b.max!.roundToDouble()), 'Estimated one-rep max', unit: 'kg'),
          ]),
          if (points.length > 1) ...[
            const SizedBox(height: Gap.l),
            Text('Heaviest set each session', style: context.t.labelMedium),
            const SizedBox(height: Gap.s),
            TrendChart(points: points, format: (v) => '${kg(v)} kg', name: 'Heaviest set'),
          ],
        ]),
      ),
    ]);
  }
}

class _Similar extends ConsumerWidget {
  const _Similar(this.e);
  final Exercise e;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final lib = ref.watch(libraryProvider).value;
    final like = [for (final o in lib?.all ?? const <Exercise>[]) if (o.id != e.id && o.family == e.family && o.group == e.group) o].take(8).toList();
    if (like.isEmpty) return Text('None in the library yet.', style: context.t.bodySmall);
    return SizedBox(
      height: 168 + (MediaQuery.textScalerOf(context).scale(16) - 16) * 3,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: like.length,
        separatorBuilder: (_, __) => const SizedBox(width: Gap.m),
        itemBuilder: (context, i) => SizedBox(
          width: 140,
          child: InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: () => push(context, ExerciseScreen(like[i])),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              ExerciseThumb(like[i], size: 104),
              const SizedBox(height: 6),
              Text(like[i].name, maxLines: 2, overflow: TextOverflow.ellipsis, style: context.t.titleSmall),
            ]),
          ),
        ),
      ),
    );
  }
}
