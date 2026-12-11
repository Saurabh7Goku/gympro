import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/dates.dart';
import '../../data/actions.dart';
import '../../data/exercise_library.dart';
import '../../data/moves.dart';
import '../../data/providers.dart';
import '../../data/session.dart';
import '../../models/models.dart';
import '../../theme/app_theme.dart';
import '../../ui/coach.dart';
import '../../ui/kit.dart';
import '../../ui/look.dart';
import '../../ui/motion.dart';
import 'cardio.dart';
import 'exercise_screens.dart';
import 'interval_timer.dart';
import 'program_editor.dart';
import 'today_tab.dart';
import '../../web/gallery.dart';
import '../../web/parts.dart';

/// The movement drawn on each body part tile, and the moment to draw it at.
const _pose = <String, (String, double, Set<String>)>{
  'chest': ('benchpress', .45, {'chest'}), 'back': ('pulldown', .4, {'lats'}), 'shoulders': ('lateral', .4, {'shoulders'}), 'biceps': ('curl:db', .4, {'biceps'}),
  'triceps': ('pushdown', .4, {'triceps'}), 'forearms': ('wristcurl', .3, {'forearms'}), 'core': ('crunch', .4, {'abdominals'}), 'glutes': ('barbridge', .35, {'glutes'}),
  'quads': ('squat:back', 0, {'quadriceps'}), 'hamstrings': ('rdl', .05, {'hamstrings'}), 'calves': ('calfraise', .4, {'calves'}), 'hips': ('sideleg', .4, {'abductors'}), 'neck': ('necknod', .4, {'neck'}),
};

class TrainTab extends ConsumerWidget {
  const TrainTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final library = ref.watch(libraryProvider);
    final mine = ref.watch(myProgramProvider);
    final assigned = ref.watch(myMemberProvider).value?.programId;
    final own = ref.watch(myProgramsProvider).value ?? const <Program>[];
    final gym = ref.watch(gymProgramsProvider).value ?? const <Program>[];
    final ready = ref.watch(allProgramsProvider).where((p) => p.builtIn).toList();
    final others = [
      for (final p in own) if (p.id != mine?.id) (p, 'Yours'),
      for (final p in gym) if (p.id != mine?.id) (p, 'From your gym'),
      for (final p in ready) if (p.id != mine?.id) (p, null),
    ];
    final wide = roomy(context);
    final top = [
      const TabHeader('Train'),
      _SearchButton(onTap: () => push(context, const ExerciseBrowser())),
      const SizedBox(height: Gap.l),
      if (mine != null) _ProgramCard(mine, library.value, tag: mine.id == assigned ? 'Your plan, from your gym' : 'Your plan', height: wide ? 250 : 190),
    ];
    final plans = Section(mine == null ? 'Pick a plan' : 'Other plans', top: mine == null ? 0 : Gap.l, action: 'Build one', onAction: () => push(context, const ProgramEditor(forGym: false)), children: [
        if (wide)
          for (final o in others) Padding(padding: const EdgeInsets.only(bottom: Gap.m), child: _ProgramCard(o.$1, library.value, tag: o.$2, height: 128))
        else SizedBox(
          height: 168 + (MediaQuery.textScalerOf(context).scale(10) - 10) * 5,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            clipBehavior: Clip.none,
            itemCount: others.length,
            separatorBuilder: (_, __) => const SizedBox(width: Gap.m),
            itemBuilder: (context, i) => SizedBox(width: 236, child: _ProgramCard(others[i].$1, library.value, tag: others[i].$2)),
          ),
        ),
      ]);
    final body = Section('Train a body part', action: 'See all', onAction: () => push(context, const ExerciseBrowser()), children: [
        Live(library, (lib) => _BodyGrid(lib)),
      ]);
    final start = Section('Or just start', children: [
        TilePair(
          _quick(context, 0, Icons.add_rounded, 'Empty workout', 'Add exercises as you go', () => startWorkout(context, ref, 'Open workout', const [])),
          _quick(context, 1, Icons.directions_run_rounded, 'Cardio', 'Log a run, ride or class', () => showCardioSheet(context, ref)),
        ),
        const SizedBox(height: Gap.m),
        TilePair(
          _quick(context, 2, Icons.timer_rounded, 'Interval timer', 'Work and rest rounds', () => push(context, const IntervalTimerScreen())),
          _quick(context, 3, Icons.self_improvement_rounded, 'Stretches', 'Warm up and cool down', () => push(context, const ExerciseBrowser(stretches: true))),
        ),
      ]);
    return wide ? PageList(side: [const SizedBox(height: 30), start, plans], children: [...top, body]) : PageList(children: [...top, plans, body, start]);
  }

  Widget _quick(BuildContext context, int i, IconData icon, String title, String sub, VoidCallback onTap) {
    final c = context.c;
    return Tile(
      index: i,
      onTap: onTap,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Icon(icon, size: 30, color: c.dark ? c.accent : c.onTile),
        const SizedBox(height: Gap.l),
        Text(title, style: context.t.titleMedium?.copyWith(color: c.onTile)),
        Text(sub, style: context.t.bodySmall?.copyWith(color: c.dark ? c.muted : c.onTile)),
      ]),
    );
  }
}

String programLine(Program p) => '${p.days.length} ${p.days.length == 1 ? 'day' : 'days'}, ${p.level.toLowerCase()}';

/// A photo for a whole program. Names decide where they can, and the rest are
/// spread out so a list of programs does not repeat one picture.
String coverForProgram(Program p, ExerciseLibrary? l) {
  final n = p.name.toLowerCase();
  if (n.contains('home')) return 'core';
  if (n.contains('stretch') || n.contains('mobility')) return 'stretch';
  if (p.days.length == 1) return coverForDay(p.days.first, l);
  const photos = ['legs', 'push', 'back', 'shoulders', 'full', 'chest'];
  return photos[p.id.runes.fold(0, (a, r) => a + r) % photos.length];
}

class _ProgramCard extends StatelessWidget {
  const _ProgramCard(this.p, this.library, {this.tag, this.height});
  final Program p;
  final ExerciseLibrary? library;
  final String? tag;
  final double? height;

  @override
  Widget build(BuildContext context) {
    final c = context.c, big = height != null;
    return Material(
      borderRadius: BorderRadius.circular(Corner.tile),
      clipBehavior: Clip.antiAlias,
      color: c.heroDeep,
      child: Stack(children: [
        Positioned.fill(child: Cover(coverForProgram(p, library), fade: c.dark ? const Color(0xFF160D0E) : c.heroDeep, fadeFrom: 0)),
        ConstrainedBox(
          constraints: BoxConstraints(minHeight: height ?? double.infinity, minWidth: double.infinity),
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(mainAxisAlignment: MainAxisAlignment.end, crossAxisAlignment: CrossAxisAlignment.start, children: [
              if (tag != null) Text(tag!, maxLines: 1, overflow: TextOverflow.ellipsis, style: context.t.labelMedium?.copyWith(color: c.yellow)),
              Text(p.name, maxLines: 2, overflow: TextOverflow.ellipsis, style: context.display(big ? 36 : 25, color: Colors.white)),
              const SizedBox(height: 2),
              Text(programLine(p), maxLines: 1, overflow: TextOverflow.ellipsis, style: context.t.bodySmall?.copyWith(color: Colors.white)),
            ]),
          ),
        ),
        Positioned.fill(child: Material(type: MaterialType.transparency, child: InkWell(onTap: () => push(context, ProgramScreen(p))))),
      ]),
    );
  }
}

class _SearchButton extends StatelessWidget {
  const _SearchButton({required this.onTap});
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Material(
        color: context.c.surface,
        shape: context.c.web ? RoundedRectangleBorder(borderRadius: BorderRadius.circular(Corner.tile)) : const StadiumBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            child: Row(children: [Icon(Icons.search_rounded, color: context.c.ink), const SizedBox(width: Gap.m), Expanded(child: Text('Search exercises, like "dumbbell chest"', style: context.t.bodyMedium?.copyWith(color: context.c.muted), maxLines: 1, overflow: TextOverflow.ellipsis))]),
          ),
        ),
      );
}

class _BodyGrid extends StatelessWidget {
  const _BodyGrid(this.library);
  final ExerciseLibrary library;
  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, box) {
        final c = context.c, scale = MediaQuery.textScalerOf(context).scale(1);
        final per = (box.maxWidth / (104 * scale.clamp(1, 1.5))).floor().clamp(2, 6);
        final w = ((box.maxWidth - Gap.s * (per - 1)) / per).floorToDouble();
        return Wrap(spacing: Gap.s, runSpacing: Gap.s, children: [
          for (final (i, g) in bodyParts.entries.indexed)
            SizedBox(
              width: w,
              child: Lift(child: Material(
                color: c.web ? plateOfPart(g.key).color : c.dark ? c.surface : _tint[i % _tint.length],
                borderRadius: BorderRadius.circular(Corner.card),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: () => push(context, ExerciseBrowser(group: g.key)),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    SizedBox(height: w * .86, width: double.infinity, child: ExcludeSemantics(child: ClipRect(child: c.web ? HoverArea(builder: (over) => _figure(context, g.key, _tint[i % _tint.length], plateOfPart(g.key), over)) : _figure(context, g.key, _tint[i % _tint.length], Plate.red, false)))),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(Gap.m, Gap.s, Gap.s, Gap.m),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        FittedBox(fit: BoxFit.scaleDown, child: Text(g.value, style: c.web ? context.t.titleMedium?.copyWith(color: plateOfPart(g.key).on) : context.t.titleSmall)),
                        Text('${library.find(group: g.key, stretches: false).length} moves', style: context.t.bodySmall?.copyWith(color: c.web ? plateOfPart(g.key).on : c.dark ? c.muted : c.ink)),
                      ]),
                    ),
                  ]),
                ),
              )),
            ),
        ]);
      });

  static const _tint = [Color(0xFFDCD0FB), Color(0xFFFFD9C7), Color(0xFFFFEBA8), Color(0xFFFFD3E5), Color(0xFFCFEFE2)];

  Widget _figure(BuildContext context, String group, Color tint, Plate plate, bool over) {
    final (key, at, muscles) = _pose[group]!;
    final move = moveFor(key), c = context.c, base = coachColors(c);
    if (move == null) return const SizedBox();
    final ink = c.web ? plateCoach(plate) : c.dark ? base : base.on(floor: Color.lerp(tint, c.ink, .1)!, prop: Color.lerp(tint, c.ink, .28)!, propEdge: Color.lerp(tint, c.ink, .4)!);
    if (c.web) return HoverLifter(move, at, muscles, ink, over: over);
    return CustomPaint(painter: CoachPainter(move, AlwaysStoppedAnimation(at), muscles, ink, inset: const EdgeInsets.fromLTRB(8, 12, 8, 7)));
  }
}

class ProgramScreen extends ConsumerWidget {
  const ProgramScreen(this.program, {super.key});
  final Program program;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final own = ref.watch(myProgramsProvider).value?.where((p) => p.id == program.id).firstOrNull;
    final gym = ref.watch(gymProgramsProvider).value?.where((p) => p.id == program.id).firstOrNull;
    final p = own ?? gym ?? program;
    final library = ref.watch(libraryProvider).value;
    final staff = ref.watch(sessionProvider).isStaff;
    final following = !staff && ref.watch(myProgramProvider)?.id == p.id;
    final assigned = ref.watch(myMemberProvider).value?.programId == p.id;
    final me = ref.read(myActionsProvider);
    return Scaffold(
      body: PageList(
        hero: PhotoHeader(
          photo: coverForProgram(p, library), title: p.name, sub: programLine(p),
          actions: [
            if (own != null || (gym != null && staff)) StageButton('Edit program', icon: Icons.edit_rounded, onTap: () => push(context, ProgramEditor(forGym: own == null, program: p))),
            if (own != null)
              StageButton('Delete program', icon: Icons.delete_outline_rounded, onTap: () async {
                if (!await confirm(context, title: 'Delete ${p.name}?', body: 'Workouts you already logged with it stay in your history.', action: 'Delete') || !context.mounted) return;
                if (await attempt(context, () => me.delete('programs', p.id), done: 'Program deleted') && context.mounted) Navigator.pop(context);
              }),
          ],
          child: staff
              ? null
              : following
                  ? Row(children: [
                      const Icon(Icons.check_circle_rounded, color: Colors.white),
                      const SizedBox(width: Gap.s),
                      Expanded(child: Text(assigned ? 'Your gym chose this for you' : 'You are following this', style: context.t.titleSmall?.copyWith(color: Colors.white))),
                      if (!assigned) TextButton(style: TextButton.styleFrom(foregroundColor: Colors.white), onPressed: () => attempt(context, () => me.follow(null), done: 'Stopped following'), child: const Text('Stop')),
                    ])
                  : SizedBox(width: double.infinity, child: FilledButton(style: photoButton(context), onPressed: () => attempt(context, () => me.follow(p.id), done: 'Your next workout is on Home'), child: const Text('Follow this plan'))),
        ),
        children: [
        if (p.about.isNotEmpty) Padding(padding: const EdgeInsets.only(top: Gap.l), child: Text(p.about, style: context.t.bodyLarge)),
        for (final day in p.days)
          Section(day.name, action: staff ? null : 'Start', onAction: () => startWorkout(context, ref, day.name, day.items), children: [
            RowGroup(children: [
              for (final i in day.items)
                Row2(
                  leading: ExerciseThumb(library?.byId[i.exerciseId], size: 48),
                  title: exerciseName(library, i.exerciseId),
                  sub: '${i.sets} x ${i.reps}${library?.byId[i.exerciseId]?.timed ?? false ? ' seconds' : ''}, rest ${clock(i.rest)}',
                  onTap: library?.byId[i.exerciseId] == null ? null : () => push(context, ExerciseScreen(library!.byId[i.exerciseId]!)),
                ),
            ]),
          ]),
      ]),
    );
  }
}
