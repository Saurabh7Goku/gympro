import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app.dart';
import '../../core/dates.dart';
import '../../core/doc_store.dart';
import '../../data/actions.dart';
import '../../data/active_workout.dart';
import '../../data/exercise_library.dart';
import '../../data/providers.dart';
import '../../data/session.dart';
import '../../logic/fitness.dart';
import '../../logic/membership.dart';
import '../../models/models.dart';
import '../../theme/app_theme.dart';
import '../../ui/kit.dart';
import '../../ui/look.dart';
import '../shared/gym_parts.dart';
import 'my_gym_tab.dart';
import 'profile_screen.dart';
import 'train_tab.dart';
import 'workout_screen.dart';
import '../../web/parts.dart';

/// The member's home: today's workout first, then how the week is going.
class TodayTab extends ConsumerWidget {
  const TodayTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final member = ref.watch(myMemberProvider).value, dark = context.c.dark;
    final rest = [
      if (member != null) _MembershipNotice(member),
      const TilePair(_WeekTile(), _FoodTile()),
      const SizedBox(height: Gap.m),
      const _Water(),
    ];
    const gym = [_Challenge(), _AtYourGym()];
    if (context.c.web && BandScope.maybeOf(context) != null) {
      final name = ref.watch(sessionProvider).name.split(' ').first;
      return PageList(side: gym, children: [TabHeader('Hey $name', actions: const [_LevelButton()]), const _Workout(), const SizedBox(height: Gap.m), ...rest]);
    }
    return dark && !roomy(context)
        ? PageList(hero: const _Workout(), side: gym, children: rest)
        : PageList(side: roomy(context) ? const [SizedBox(height: 68), ...gym] : gym, children: [const _Greeting(), const _Workout(), const SizedBox(height: Gap.m), ...rest]);
  }
}

class _Greeting extends ConsumerWidget {
  const _Greeting();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.c, name = ref.watch(sessionProvider).name, hour = DateTime.now().hour;
    final ink = c.dark ? Colors.white : c.ink, over = c.dark && !roomy(context);
    final first = name.split(' ').first;
    return Padding(
      padding: EdgeInsets.only(top: over ? 0 : Gap.s, bottom: over ? 0 : Gap.m),
      child: Row(children: [
        Expanded(
          child: Semantics(
            header: true,
            child: over
                ? Text('${hour < 12 ? 'Morning' : hour < 17 ? 'Afternoon' : 'Evening'}, $first', maxLines: 1, overflow: TextOverflow.ellipsis, style: context.t.titleMedium?.copyWith(color: ink))
                : Text('Hey $first', maxLines: 1, overflow: TextOverflow.ellipsis, style: context.t.headlineMedium),
          ),
        ),
        const _LevelButton(),
      ]),
    );
  }
}

class _LevelButton extends ConsumerWidget {
  const _LevelButton();
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.c, name = ref.watch(sessionProvider).name, level = levelOf(ref.watch(pointsProvider)).level;
    final ink = c.dark ? Colors.white : c.ink;
    return Semantics(
      button: true,
      label: 'Level $level. Open your profile',
      excludeSemantics: true,
      onTap: () => push(context, const ProfileScreen()),
      child: Material(
        color: c.dark ? const Color(0xB0130D0E) : c.surface,
        shape: const StadiumBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => push(context, const ProfileScreen()),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 6, 6, 6),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              Icon(Icons.bolt_rounded, size: 21, color: c.dark ? c.yellow : c.accent),
              const SizedBox(width: 4),
              Text('Level $level', style: context.t.labelMedium?.copyWith(color: ink)),
              const SizedBox(width: Gap.s),
              Monogram(name, size: 36),
            ]),
          ),
        ),
      ),
    );
  }
}

class _MembershipNotice extends ConsumerWidget {
  const _MembershipNotice(this.member);
  final Member member;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = member.standing();
    final end = parseDay(member.endsOn);
    final c = context.c;
    final text = switch (s) {
      Standing.expired => 'Your membership ended ${dayPhrase(end!)}',
      Standing.dueSoon => 'Your membership ends ${dayPhrase(end!)}',
      _ when member.due > 0 => '${money(member.due)} is still to pay',
      _ => null,
    };
    if (text == null) return const SizedBox();
    final late = s == Standing.expired;
    return Padding(
      padding: const EdgeInsets.only(bottom: Gap.m),
      child: Panel(
        color: late ? c.redTint : c.yellowTint,
        padding: const EdgeInsets.fromLTRB(Gap.l, 6, 6, 6),
        child: Row(children: [
          Icon(late ? Icons.error_outline_rounded : Icons.schedule_rounded, color: late ? c.red : c.yellowInk),
          const SizedBox(width: Gap.m),
          Expanded(child: Text(text, style: context.t.titleSmall)),
          TextButton(style: TextButton.styleFrom(foregroundColor: c.ink), onPressed: () => push(context, const PayScreen()), child: Text(member.due > 0 && s == Standing.active ? 'Pay' : 'Renew')),
        ]),
      ),
    );
  }
}

/// Starts a program day, asking first if another workout is already open.
Future<void> startWorkout(BuildContext context, WidgetRef ref, String name, List<ProgramItem> items) async {
  final active = ref.read(activeWorkoutProvider);
  if (active != null) {
    final replace = await confirm(context, title: 'A workout is already open', body: '"${active.name}" has ${active.done} finished sets. Starting a new one discards them.', action: 'Discard and start');
    if (!replace) return;
  }
  final library = await ref.read(libraryProvider.future);
  ref.read(activeWorkoutProvider.notifier).start(name, items: items, library: library);
  if (context.mounted) push(context, const WorkoutScreen());
}

/// Today's workout on a photo. Fills the top of the screen in the dark look
/// and sits on a card in the light one.
class _Workout extends ConsumerWidget {
  const _Workout();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final active = ref.watch(activeWorkoutProvider);
    final next = ref.watch(nextDayProvider);
    final today = dayKey(ref.watch(todayProvider));
    final done = ref.watch(workoutsProvider).value?.where((w) => dayKey(w.startedAt) == today).firstOrNull;
    final library = ref.watch(libraryProvider).value;
    if (active != null) {
      return _hero(
        context, photo: coverFor(active.name, active.items.map((i) => i.group)), title: active.name, sub: '${active.done} of ${active.total} sets done',
        extra: Segments.count(active.done, active.total, label: '${active.done} of ${active.total} sets done', on: Colors.white, off: Colors.white.withValues(alpha: .3)),
        action: 'Resume', onAction: () => push(context, const WorkoutScreen()),
      );
    }
    if (next == null) {
      return _hero(context, photo: 'welcome', title: 'Pick a plan', sub: 'Follow one your gym wrote or a ready-made one.', action: 'See plans', onAction: () => ref.read(tabProvider.notifier).go(1));
    }
    final day = next.program.days[next.index];
    final points = workoutPoints(sets: day.items.fold(0, (a, i) => a + i.sets));
    return _hero(
      context, photo: coverForDay(day, library), title: day.name,
      sub: done != null ? '${done.name} is done. This one is next.' : '${day.items.length} exercises, about ${day.minutes} min. Worth $points points.',
      action: 'Start', onAction: () => startWorkout(context, ref, day.name, day.items),
      more: 'See plan', onMore: () => push(context, ProgramScreen(next.program)),
    );
  }

  Widget _hero(BuildContext context, {required String photo, required String title, required String sub, Widget? extra, required String action, required VoidCallback onAction, String? more, VoidCallback? onMore}) {
    final c = context.c;
    final size = title.length <= 9 ? 76.0 : title.length <= 15 ? 58.0 : 44.0;
    final words = Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
      MediaQuery.withClampedTextScaling(maxScaleFactor: 1.2, child: Text(title, maxLines: 2, overflow: TextOverflow.ellipsis, style: context.display(c.dark ? size : size * .78, color: Colors.white))),
      SizedBox(height: c.dark ? 2 : 6),
      Text(sub, style: context.t.bodyMedium?.copyWith(color: Colors.white)),
      if (extra != null) Padding(padding: const EdgeInsets.only(top: Gap.m), child: extra),
      const SizedBox(height: Gap.l),
      Row(children: [
        Expanded(
          child: FilledButton(
            style: photoButton(context),
            onPressed: onAction,
            child: Row(mainAxisSize: MainAxisSize.min, children: [const Icon(Icons.play_arrow_rounded, size: 24), const SizedBox(width: 6), Flexible(child: Text(action, maxLines: 1, overflow: TextOverflow.ellipsis))]),
          ),
        ),
        if (more != null) ...[const SizedBox(width: Gap.s), OutlinedButton(style: onHeroButton(context), onPressed: onMore, child: Text(more))],
      ]),
    ]);
    if (!c.dark || roomy(context)) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(Corner.hero),
        child: Stack(children: [
          Positioned.fill(child: Cover(photo, fade: c.dark ? const Color(0xFF180C0E) : c.heroDeep, fadeFrom: .3)),
          ConstrainedBox(
            constraints: BoxConstraints(minHeight: roomy(context) ? 430 : 330),
            child: Padding(padding: const EdgeInsets.fromLTRB(20, 140, 20, 18), child: Align(alignment: Alignment.bottomLeft, heightFactor: 1, child: words)),
          ),
        ]),
      );
    }
    final side = ((MediaQuery.sizeOf(context).width - 760) / 2).clamp(0.0, 600.0);
    return Stack(children: [
      Positioned.fill(child: Cover(photo, fade: c.bg, fadeFrom: .38, shade: true)),
      Padding(
        padding: EdgeInsets.fromLTRB(Gap.page + side, MediaQuery.paddingOf(context).top + Gap.m, Gap.page + side, Gap.l),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [const _Greeting(), const SizedBox(height: 232), words]),
      ),
    ]);
  }
}

class _WeekTile extends ConsumerWidget {
  const _WeekTile();
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final today = ref.watch(todayProvider), days = ref.watch(activeDaysProvider), c = context.c;
    final streak = weekStreak(days, now: today);
    final done = days.where((d) => d.compareTo(dayKey(mondayOf(today))) >= 0).length;
    return Tile(
      index: 0,
      onTap: () => ref.read(tabProvider.notifier).go(3),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Icon(Icons.local_fire_department_rounded, size: 22, color: c.dark ? c.yellow : c.onTile),
          const SizedBox(width: 4),
          Expanded(child: Text('This week', maxLines: 1, overflow: TextOverflow.ellipsis, style: context.t.labelMedium?.copyWith(color: c.onTile))),
        ]),
        const SizedBox(height: Gap.s),
        Figure(streak > 1 ? '$streak' : '$done', streak > 1 ? 'weeks in a row' : done == 1 ? 'day so far' : 'days so far', size: 52, color: c.onTile),
        const Spacer(),
        const SizedBox(height: Gap.m),
        WeekBars(days: days, today: today, height: 34),
      ]),
    );
  }
}

class _FoodTile extends ConsumerWidget {
  const _FoodTile();
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final day = dayKey(ref.watch(todayProvider)), c = context.c;
    final entries = ref.watch(foodDayProvider(day)).value ?? const <FoodEntry>[];
    final t = ref.watch(targetsProvider).targets;
    final kcal = entries.fold<double>(0, (a, e) => a + e.kcal).round(), protein = entries.fold<double>(0, (a, e) => a + e.protein).round();
    final left = t.kcal - kcal;
    return Tile(
      index: 1,
      onTap: () => ref.read(tabProvider.notifier).go(2),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          Icon(Icons.restaurant_rounded, size: 20, color: c.dark ? c.yellow : c.onTile),
          const SizedBox(width: 5),
          Expanded(child: Text('Food today', maxLines: 1, overflow: TextOverflow.ellipsis, style: context.t.labelMedium?.copyWith(color: c.onTile))),
        ]),
        const SizedBox(height: Gap.m),
        Expanded(
          child: Center(
            child: _FoodGauge(
              value: t.kcal == 0 ? 0 : kcal / t.kcal,
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                FittedBox(child: Text(grouped(left.abs()), textScaler: TextScaler.noScaling, style: context.display(34, color: c.onTile))),
              ]),
            ),
          ),
        ),
        const SizedBox(height: 4),
        Text(left >= 0 ? 'calories left' : 'calories over', textAlign: TextAlign.center, style: context.t.bodySmall?.copyWith(color: c.onTile)),
        Text('$protein of ${t.protein} g protein', textAlign: TextAlign.center, style: context.t.bodySmall?.copyWith(color: c.onTile)),
      ]),
    );
  }
}

class _FoodGauge extends StatelessWidget {
  const _FoodGauge({required this.value, required this.child});
  final double value;
  final Widget child;
  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Gauge(value: value, width: 118, color: c.dark ? c.yellow : c.onTile, track: c.dark ? c.line : c.onTile.withValues(alpha: .18), child: SizedBox(width: 82, child: child));
  }
}

class _Water extends ConsumerWidget {
  const _Water();
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final day = dayKey(ref.watch(todayProvider)), c = context.c;
    final goal = ref.watch(targetsProvider).targets.waterMl, water = ref.watch(dayLogProvider(day)).value?.whole('waterMl') ?? 0;
    return Panel(
      padding: const EdgeInsets.fromLTRB(Gap.l, Gap.m, Gap.m, Gap.m),
      child: Row(children: [
        Icon(Icons.water_drop_rounded, color: c.fat),
        const SizedBox(width: Gap.m),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('${litres(water)} of ${litres(goal)} litres', style: context.t.titleSmall),
            const SizedBox(height: 7),
            Meter(value: water, of: goal, color: c.fat, height: 8, label: 'Water, $water of $goal millilitres'),
          ]),
        ),
        const SizedBox(width: Gap.m),
        OutlinedButton(
          style: OutlinedButton.styleFrom(minimumSize: const Size(64, 48), padding: const EdgeInsets.symmetric(horizontal: 14)),
          onPressed: () => ref.read(myActionsProvider).addWater(day, 250),
          child: const Text('+ 250 ml', semanticsLabel: 'Add 250 millilitres of water'),
        ),
      ]),
    );
  }
}

class _Challenge extends ConsumerWidget {
  const _Challenge();
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final today = dayKey(ref.watch(todayProvider)), me = ref.watch(sessionProvider).memberId, c = context.c;
    final on = (ref.watch(challengesProvider).value ?? const <Doc>[]).where((d) => d.data.str('startsOn').compareTo(today) <= 0 && d.data.str('endsOn').compareTo(today) >= 0).firstOrNull;
    if (on == null) return const SizedBox();
    final ranked = [...?ref.watch(scoresProvider(on.id)).value]..sort((a, b) => b.data.whole('value').compareTo(a.data.whole('value')));
    final mine = ranked.indexWhere((s) => s.data.str('memberId') == me);
    final shown = mine > 4 ? [...ranked.take(4), ranked[mine]] : ranked.take(5).toList();
    void open() => push(context, ChallengeScreen(on));
    return Padding(
      padding: const EdgeInsets.only(top: Gap.m),
      child: Panel(
        onTap: open,
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(children: [
            Expanded(child: Text(on.data.str('title'), style: context.t.titleMedium)),
            if (mine >= 0) Padding(padding: const EdgeInsets.only(left: Gap.s), child: Text('You are ${ordinal(mine + 1)}', style: context.t.bodySmall)),
          ]),
          const SizedBox(height: Gap.m),
          if (shown.isEmpty) Text('Nobody is on the board yet.', style: context.t.bodySmall),
          Row(children: [
            for (var i = 0; i < shown.length; i++) ...[
              if (i > 0) const SizedBox(width: Gap.s),
              Expanded(child: _score(context, shown[i], mine: shown[i].data.str('memberId') == me, first: i == 0, c: c)),
            ],
          ]),
        ]),
      ),
    );
  }

  Widget _score(BuildContext context, Doc s, {required bool mine, required bool first, required Look c}) {
    final (fill, ink) = mine ? (c.dark ? c.fill : c.pop, c.dark ? Colors.white : c.onPop) : first ? (c.dark ? Colors.white : c.fill, c.dark ? c.bg : Colors.white) : (c.sunken, c.ink);
    return Column(children: [
      Container(
        height: 46,
        alignment: Alignment.center,
        decoration: ShapeDecoration(color: fill, shape: const StadiumBorder()),
        child: Text('${s.data.whole('value')}', textScaler: TextScaler.noScaling, style: context.t.titleMedium?.copyWith(color: ink)),
      ),
      const SizedBox(height: 5),
      Text(mine ? 'You' : s.data.str('name').split(' ').first, maxLines: 1, overflow: TextOverflow.ellipsis, style: mine ? context.t.labelMedium : context.t.bodySmall),
    ]);
  }
}

class _AtYourGym extends ConsumerWidget {
  const _AtYourGym();
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final gym = ref.watch(gymProvider).value, member = ref.watch(myMemberProvider).value;
    final notice = ref.watch(noticesProvider).value?.firstOrNull;
    final next = upcoming(ref.watch(classesProvider).value ?? const [], DateTime.now()).firstOrNull;
    final end = parseDay(member?.endsOn);
    return Section('At your gym', children: [
      RowGroup(children: [
        Row2(
          leading: const IconTile(Icons.badge_rounded),
          title: gym?.name ?? 'My gym',
          sub: member == null ? 'Card, classes and fees' : end == null ? 'Your card, classes and fees' : '${member.planName}, ${end.isBefore(ref.watch(todayProvider)) ? 'ended' : 'until'} ${niceDay(end)}',
          onTap: () => push(context, const MyGymScreen()),
        ),
        if (next != null)
          Row2(
            leading: const IconTile(Icons.event_rounded, tone: 1),
            title: next.doc.data.str('name'),
            sub: 'Next class, ${relativeDay(next.at) == niceDay(next.at) ? niceWeekday(next.at) : relativeDay(next.at).toLowerCase()} ${niceTime(next.at)}',
            onTap: () => push(context, const MyGymScreen()),
          ),
        if (notice != null)
          Row2(
            leading: const IconTile(Icons.campaign_rounded, tone: 2),
            title: notice.data.str('title'),
            sub: notice.data.str('body').length > 80 ? '${notice.data.str('body').substring(0, 78)}...' : notice.data.str('body'),
            onTap: () => push(context, const NoticesScreen()),
          ),
      ]),
    ]);
  }
}

String litres(int ml) => kg(ml / 1000);
String ordinal(int n) => '$n${n % 100 >= 11 && n % 100 <= 13 ? 'th' : switch (n % 10) { 1 => 'st', 2 => 'nd', 3 => 'rd', _ => 'th' }}';

/// Used by several screens to resolve exercise names while data loads.
String exerciseName(ExerciseLibrary? l, String id) => l?.byId[id]?.name ?? id.replaceAll('_', ' ');
