import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/cloud_store.dart';
import 'data/actions.dart';
import 'data/active_workout.dart';
import 'data/providers.dart';
import 'data/session.dart';
import 'models/models.dart';
import 'features/auth/auth_screens.dart';
import 'features/member/food_tab.dart';
import 'features/member/my_gym_tab.dart';
import 'features/member/progress_tab.dart';
import 'features/member/today_tab.dart';
import 'features/member/train_tab.dart';
import 'features/member/workout_screen.dart';
import 'features/owner/coaching_tab.dart';
import 'features/owner/desk_tab.dart';
import 'features/owner/members_tab.dart';
import 'features/owner/money_tab.dart';
import 'features/owner/more_tab.dart';
import 'theme/app_theme.dart';
import 'ui/kit.dart';
import 'ui/look.dart';
import 'web/shell.dart';

class GymProApp extends ConsumerWidget {
  const GymProApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final stage = ref.watch(sessionProvider.select((s) => s.stage));
    final who = ref.watch(sessionProvider.select((s) => '${s.uid}${s.role}${s.stage}'));
    return MaterialApp(
      // A new key clears any open pages when someone signs in or out.
      key: ValueKey(who),
      title: 'GymPro',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(Brightness.light),
      darkTheme: buildTheme(Brightness.dark),
      themeMode: ref.watch(themeModeProvider),
      builder: (context, child) => SystemBars(light: context.c.dark, child: child!),
      home: switch (stage) {
        Stage.loading => const Scaffold(body: Center(child: CircularProgressIndicator())),
        Stage.welcome => const WelcomeScreen(),
        Stage.chooseGym => const ChooseGymScreen(),
        Stage.waiting => const WaitingScreen(),
        Stage.ready => const Shell(),
      },
    );
  }
}

typedef _Tab = ({String label, IconData icon, IconData on, Widget page});

/// Lets any tab move to another one, such as from a summary to its details.
final tabProvider = NotifierProvider<CurrentTab, int>(CurrentTab.new);

class CurrentTab extends Notifier<int> {
  @override
  int build() {
    ref.watch(sessionProvider.select((s) => (s.uid, s.role)));
    return 0;
  }

  void go(int i) => state = i;
}

class Shell extends ConsumerStatefulWidget {
  const Shell({super.key});
  @override
  ConsumerState<Shell> createState() => _ShellState();
}

class _ShellState extends ConsumerState<Shell> {
  final _opened = <int>{0};
  late final StreamSubscription<Object> _errors;

  static const _member = <_Tab>[
    (label: 'Home', icon: Icons.home_outlined, on: Icons.home_rounded, page: TodayTab()),
    (label: 'Train', icon: Icons.fitness_center_outlined, on: Icons.fitness_center_rounded, page: TrainTab()),
    (label: 'Food', icon: Icons.restaurant_outlined, on: Icons.restaurant_rounded, page: FoodTab()),
    (label: 'Progress', icon: Icons.insights_rounded, on: Icons.insights_rounded, page: ProgressTab()),
  ];
  static const _desk = (label: 'Desk', icon: Icons.storefront_outlined, on: Icons.storefront_rounded, page: DeskTab());
  static const _people = (label: 'Members', icon: Icons.groups_outlined, on: Icons.groups_rounded, page: MembersTab());
  static const _money = (label: 'Money', icon: Icons.payments_outlined, on: Icons.payments_rounded, page: MoneyTab());
  static const _coaching = (label: 'Coaching', icon: Icons.assignment_outlined, on: Icons.assignment_rounded, page: CoachingTab());
  static const _more = (label: 'More', icon: Icons.menu_rounded, on: Icons.menu_rounded, page: MoreTab());

  @override
  void initState() {
    super.initState();
    _errors = CloudStore.lateErrors.stream.listen((e) {
      if (mounted) say(context, 'A change was not saved. ${SessionController.explain(e)}');
    });
  }

  @override
  void dispose() {
    _errors.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final session = ref.watch(sessionProvider);
    final tabs = session.isOwner ? <_Tab>[_desk, _people, _money, if (onWeb && MediaQuery.sizeOf(context).width >= 760) _coaching, _more] : session.isStaff ? const <_Tab>[_desk, _people, _coaching, _more] : _member;
    final at = ref.watch(tabProvider).clamp(0, tabs.length - 1);
    _opened.add(at);
    if (!session.isStaff) {
      // Keep this member's challenge totals current as records change.
      ref.listen(workoutsProvider, (_, __) => _sync());
      ref.listen(challengesProvider, (_, __) => _sync());
      if (session.memberId case final id?) ref.listen(memberVisitsProvider(id), (_, __) => _sync());
    }
    final body = IndexedStack(
      index: at,
      children: [for (var i = 0; i < tabs.length; i++) _opened.contains(i) ? tabs[i].page : const SizedBox()],
    );
    void go(int i) => ref.read(tabProvider.notifier).go(i);
    void scan() => session.isStaff ? scanMember(context, ref) : scanAtGym(context, ref);
    final live = !session.isStaff && ref.watch(activeWorkoutProvider.select((w) => w != null));
    return LayoutBuilder(builder: (context, box) {
      final wide = box.maxWidth >= 760, look = context.c;
      if (onWeb && wide) {
        return PopScope(
          canPop: at == 0,
          onPopInvokedWithResult: (popped, _) {
            if (!popped) go(0);
          },
          child: WebShell(tabs: [for (final t in tabs) (label: t.label, icon: t.on, page: t.page)], at: at, go: go, scan: scan, footer: live ? const _WorkoutBar() : null),
        );
      }
      final page = Column(children: [
        if (session.demo) _DemoBar(session),
        Expanded(child: MediaQuery.removePadding(context: context, removeTop: session.demo, child: body)),
        if (live && wide) const _WorkoutBar(),
      ]);
      return PopScope(
        canPop: at == 0,
        onPopInvokedWithResult: (popped, _) {
          if (!popped) go(0);
        },
        child: Theme(data: onWeb ? buildTheme(Theme.of(context).brightness, plateOf(tabs[at].label)) : Theme.of(context), child: Scaffold(
          extendBody: !wide,
          body: !wide
              ? page
              : Row(children: [
                  ColoredBox(
                    color: look.nav,
                    child: SafeArea(
                      child: NavigationRail(
                        selectedIndex: at,
                        onDestinationSelected: go,
                        extended: box.maxWidth >= 1100,
                        minExtendedWidth: 200,
                        labelType: box.maxWidth >= 1100 ? NavigationRailLabelType.none : NavigationRailLabelType.all,
                        leading: Padding(
                          padding: const EdgeInsets.symmetric(vertical: Gap.l),
                          child: FloatingActionButton(heroTag: 'scan', elevation: 0, shape: const CircleBorder(), backgroundColor: look.scan, foregroundColor: look.onScan, tooltip: session.isStaff ? 'Scan a member' : 'Check in', onPressed: scan, child: const Icon(Icons.qr_code_scanner_rounded)),
                        ),
                        destinations: [for (final t in tabs) NavigationRailDestination(icon: Icon(t.icon), selectedIcon: Icon(t.on), label: Text(t.label), padding: const EdgeInsets.symmetric(vertical: 4))],
                      ),
                    ),
                  ),
                  Expanded(child: page),
                ]),
          bottomNavigationBar: wide
              ? null
              : Column(mainAxisSize: MainAxisSize.min, children: [
                  if (live) const _WorkoutBar(),
                  _NavBar(tabs: tabs, at: at, go: go, scan: scan, scanLabel: session.isStaff ? 'Scan' : 'Check in'),
                ]),
        )),
      );
    });
  }

  void _sync() => unawaited(ref.read(myActionsProvider).syncChallenges().catchError((Object _) {}));
}

/// Two tabs either side of the scan button. A full-width navy bar in the light
/// look and a floating pill in the dark one.
class _NavBar extends StatelessWidget {
  const _NavBar({required this.tabs, required this.at, required this.go, required this.scan, required this.scanLabel});
  final List<_Tab> tabs;
  final int at;
  final ValueChanged<int> go;
  final VoidCallback scan;
  final String scanLabel;

  @override
  Widget build(BuildContext context) {
    final c = context.c, safe = MediaQuery.paddingOf(context).bottom;
    Widget item(int i) => Expanded(child: _NavItem(tab: tabs[i], on: i == at, onTap: () => go(i)));
    final row = Row(children: [
      item(0),
      item(1),
      Expanded(
        child: Semantics(
          button: true,
          label: scanLabel,
          excludeSemantics: true,
          onTap: scan,
          child: Center(
            child: Transform.translate(
              offset: Offset(0, c.dark ? -16 : 0),
              child: Container(
                decoration: c.dark ? BoxDecoration(shape: BoxShape.circle, border: Border.all(color: c.bg, width: 5)) : null,
                child: Material(
                  color: c.scan,
                  shape: c.dark ? const CircleBorder() : RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(onTap: scan, child: SizedBox.square(dimension: c.dark ? 64 : 56, child: Icon(Icons.qr_code_scanner_rounded, color: c.onScan, size: 28))),
                ),
              ),
            ),
          ),
        ),
      ),
      item(2),
      item(3),
    ]);
    return SystemBars(light: true, solid: true, child: MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.25,
      child: c.dark
          ? Container(
              // The page fades out behind the floating bar.
              decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [c.bg.withValues(alpha: 0), c.bg], stops: const [0, .6])),
              padding: EdgeInsets.fromLTRB(14, Gap.m, 14, safe + Gap.m),
              child: DecoratedBox(
                decoration: BoxDecoration(color: c.nav, borderRadius: BorderRadius.circular(36), boxShadow: const [BoxShadow(color: Color(0x99000000), blurRadius: 24, offset: Offset(0, 8))]),
                child: Padding(padding: const EdgeInsets.symmetric(horizontal: 8), child: SizedBox(height: 70, child: row)),
              ),
            )
          : DecoratedBox(
              decoration: BoxDecoration(color: c.nav, borderRadius: const BorderRadius.vertical(top: Radius.circular(30))),
              child: Padding(padding: EdgeInsets.fromLTRB(10, 10, 10, 10 + safe), child: SizedBox(height: 62, child: row)),
            ),
    ));
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({required this.tab, required this.on, required this.onTap});
  final _Tab tab;
  final bool on;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.c, filled = on && !c.dark, ink = filled ? c.onPop : on ? c.navOn : c.navInk;
    return Semantics(
      button: true,
      selected: on,
      label: tab.label,
      excludeSemantics: true,
      onTap: onTap,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(22),
          child: AnimatedContainer(
            duration: MediaQuery.disableAnimationsOf(context) ? Duration.zero : const Duration(milliseconds: 200),
            margin: const EdgeInsets.symmetric(horizontal: 2),
            decoration: BoxDecoration(color: filled ? c.navMark : c.navMark.withValues(alpha: 0), borderRadius: BorderRadius.circular(22)),
            child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
              Icon(on ? tab.on : tab.icon, color: ink, size: 26),
              const SizedBox(height: 3),
              FittedBox(child: Text(tab.label, style: context.t.labelSmall?.copyWith(color: ink, fontSize: 12))),
            ]),
          ),
        ),
      ),
    );
  }
}

class _DemoBar extends ConsumerWidget {
  const _DemoBar(this.session);
  final Session session;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final other = session.isStaff ? Role.member : Role.owner, c = context.c;
    final style = TextButton.styleFrom(foregroundColor: c.ink, textStyle: context.t.labelMedium, padding: const EdgeInsets.symmetric(horizontal: 12));
    return Material(
      color: c.sunken,
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.only(left: Gap.page, right: Gap.xs),
          child: Row(children: [
            Expanded(child: Text('Sample gym', style: context.t.labelMedium)),
            TextButton(style: style, onPressed: () => ref.read(sessionProvider.notifier).openDemo(other), child: Text(other == Role.member ? 'See member side' : 'See owner side')),
            TextButton(style: style, onPressed: () => leaveSample(ref), child: const Text('Exit')),
          ]),
        ),
      ),
    );
  }
}

class _WorkoutBar extends ConsumerWidget {
  const _WorkoutBar();
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final w = ref.watch(activeWorkoutProvider), c = context.c;
    if (w == null) return const SizedBox();
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: Gap.s),
      child: Material(
        color: c.hero,
        shape: const StadiumBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => push(context, const WorkoutScreen()),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 8, 8),
            child: Row(children: [
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(w.name, style: context.t.titleSmall?.copyWith(color: c.onHero), maxLines: 1, overflow: TextOverflow.ellipsis),
                  Text('${w.done} of ${w.total} sets', style: context.t.bodySmall?.copyWith(color: c.onHero)),
                ]),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 11),
                decoration: ShapeDecoration(color: c.pop, shape: const StadiumBorder()),
                child: Text('Resume', style: context.t.labelMedium?.copyWith(color: c.onPop)),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}
