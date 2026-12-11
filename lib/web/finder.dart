import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/providers.dart';
import '../data/session.dart';
import '../features/member/exercise_screens.dart';
import '../features/member/profile_screen.dart';
import '../features/owner/member_screens.dart';
import '../features/owner/more_tab.dart';
import '../ui/look.dart';
import '../models/models.dart';
import '../theme/app_theme.dart';
import '../ui/kit.dart';
import '../ui/motion.dart';
import 'parts.dart';

typedef _Hit = ({Widget lead, String title, String sub, VoidCallback run});

/// One box that finds members, exercises and actions. Opens with Ctrl K.
Future<void> showFinder(BuildContext context, {required List<(String, IconData)> tabs, required ValueChanged<int> go, required VoidCallback scan}) =>
    showCard<void>(context, title: 'Find anything', maxWidth: 640, child: _Finder(page: context, tabs: tabs, go: go, scan: scan));

class _Finder extends ConsumerStatefulWidget {
  const _Finder({required this.page, required this.tabs, required this.go, required this.scan});
  /// The page underneath, which the choice opens from.
  final BuildContext page;
  final List<(String, IconData)> tabs;
  final ValueChanged<int> go;
  final VoidCallback scan;
  @override
  ConsumerState<_Finder> createState() => _FinderState();
}

class _FinderState extends ConsumerState<_Finder> {
  String _q = '';
  int _at = 0;

  List<_Hit> _hits() {
    final s = ref.watch(sessionProvider), q = _q.trim().toLowerCase(), page = widget.page;
    final library = ref.watch(libraryProvider).value;
    Widget icon(IconData i) => IconTile(i, tone: s.isStaff ? 1 : 0);
    final actions = <_Hit>[
      for (final (i, t) in widget.tabs.indexed) (lead: icon(t.$2), title: 'Go to ${t.$1}', sub: 'Section', run: () => widget.go(i)),
      (lead: icon(Icons.qr_code_scanner_rounded), title: s.isStaff ? 'Scan a member' : 'Check in at the gym', sub: 'Uses the camera', run: widget.scan),
      if (s.isStaff) ...[
        (lead: icon(Icons.person_add_alt_1_rounded), title: 'Add member', sub: 'Name, phone and plan', run: () => showMemberForm(page)),
        (lead: icon(Icons.qr_code_2_rounded), title: 'Show the check-in code', sub: 'For the front desk', run: () => push(page, const PosterScreen())),
        (lead: icon(Icons.campaign_rounded), title: 'Post a notice', sub: 'Holidays, offers and news', run: () => push(page, const NoticeAdmin())),
        (lead: icon(Icons.event_rounded), title: 'Edit classes', sub: 'Weekly timetable', run: () => push(page, const ClassAdmin())),
        (lead: icon(Icons.contact_phone_rounded), title: 'Open enquiries', sub: 'People who asked about joining', run: () => push(page, const LeadsScreen())),
      ] else
        (lead: icon(Icons.person_rounded), title: 'Open your profile', sub: 'Goals, height and weight', run: () => push(page, const ProfileScreen())),
    ];
    return [
      if (q.isNotEmpty && s.isStaff)
        for (final m in searchMembers(ref.watch(membersProvider).value ?? const <Member>[], q).take(5))
          (lead: Monogram(m.name, size: 42), title: m.name, sub: '${m.phone}, ${m.standing().label.toLowerCase()}', run: () => push(page, MemberScreen(m.id))),
      for (final a in actions) if (q.isEmpty || a.title.toLowerCase().contains(q) || a.sub.toLowerCase().contains(q)) a,
      if (q.length > 1 && library != null)
        for (final e in library.find(query: q).take(5)) (lead: ExerciseThumb(e, size: 42, wide: 1), title: e.name, sub: 'Exercise', run: () => push(page, ExerciseScreen(e))),
    ].take(9).toList();
  }

  void _run(_Hit h) {
    Navigator.pop(context);
    h.run();
  }

  @override
  Widget build(BuildContext context) {
    final hits = _hits(), at = hits.isEmpty ? 0 : _at.clamp(0, hits.length - 1), c = context.c;
    void move(int by) => setState(() => _at = hits.isEmpty ? 0 : (at + by) % hits.length);
    return CallbackShortcuts(
      bindings: {const SingleActivator(LogicalKeyboardKey.arrowDown): () => move(1), const SingleActivator(LogicalKeyboardKey.arrowUp): () => move(-1)},
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        TextField(
          autofocus: true,
          onChanged: (v) => setState(() {
            _q = v;
            _at = 0;
          }),
          onSubmitted: (_) => hits.isEmpty ? null : _run(hits[at]),
          decoration: InputDecoration(hintText: ref.read(sessionProvider).isStaff ? 'A member, an exercise or something to do' : 'An exercise or something to do', prefixIcon: const Icon(Icons.search_rounded)),
        ),
        const SizedBox(height: Gap.m),
        if (hits.isEmpty) Padding(padding: const EdgeInsets.all(Gap.m), child: Text('Nothing matches "$_q".', style: context.t.bodyMedium)),
        for (final (i, h) in hits.indexed)
          MouseRegion(
            onEnter: (_) => setState(() => _at = i),
            child: Material(
              color: i == at ? c.accentTint : Colors.transparent,
              borderRadius: BorderRadius.circular(Corner.field),
              clipBehavior: Clip.antiAlias,
              child: Row2(leading: h.lead, title: h.title, sub: h.sub, onTap: () => _run(h)),
            ),
          ),
      ]),
    );
  }
}
