import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../app.dart';
import '../../core/dates.dart';
import '../../core/doc_store.dart';
import '../../data/actions.dart';
import '../../data/providers.dart';
import '../../data/session.dart';
import '../../logic/membership.dart';
import '../../models/models.dart';
import '../../theme/app_theme.dart';
import '../../ui/charts.dart';
import '../../ui/kit.dart';
import '../../ui/look.dart';
import '../shared/gym_parts.dart';
import '../shared/scan_screen.dart';
import 'member_screens.dart';
import 'money_tab.dart';
import 'more_tab.dart';

/// The front desk: how the gym is doing, then the one thing that needs doing.
class DeskTab extends ConsumerWidget {
  const DeskTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(sessionProvider), c = context.c;
    final today = ref.watch(todayProvider), key = dayKey(today);
    final members = ref.watch(membersProvider).value ?? const <Member>[];
    final visits = ref.watch(attendanceProvider).value ?? const <Doc>[];
    final now = [for (final v in visits) if (v.data.str('date') == key) v]..sort((a, b) => b.data.str('at').compareTo(a.data.str('at')));
    final due = [for (final m in members) if (m.standing() == Standing.dueSoon || m.standing() == Standing.expired) m]..sort((a, b) => a.endsOn!.compareTo(b.endsOn!));
    final soon = due.where((m) => m.standing() == Standing.dueSoon).length;
    final active = members.where((m) => m.standing() == Standing.active || m.standing() == Standing.dueSoon).length;
    final gym = ref.watch(gymProvider).value?.name ?? 'Front desk';
    Widget tile(int i, IconData icon, int n, String label, VoidCallback onTap) => Tile(
          index: i,
          onTap: onTap,
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Icon(icon, color: c.dark ? c.accent : c.onTile), const SizedBox(height: Gap.m), Figure('$n', label, size: 50, color: c.onTile)]),
        );
    final wide = roomy(context);
    final urgent = [
      const _NeedsYou(),
      Section('Renewals', action: due.length > 5 ? 'See all' : null, onAction: () => ref.read(tabProvider.notifier).go(1), children: [
        if (due.isEmpty) Text('Nobody is due in the next 7 days.', style: context.t.bodyMedium?.copyWith(color: c.muted)),
        if (due.isNotEmpty) RowGroup(children: [for (final m in due.take(5)) _DueRow(m)]),
      ]),
    ];
    final rest = [
      if (visits.isNotEmpty) Section('Busy times, last 4 weeks', children: [Panel(child: _BusyHours(visits, today))]),
      Section('In today', action: now.length > 5 ? 'See all' : null, onAction: () => _visitors(context, now), children: [
        if (now.isEmpty) Text('No check-ins yet.', style: context.t.bodyMedium?.copyWith(color: c.muted)),
        if (now.isNotEmpty) _VisitorList(now.take(5).toList()),
      ]),
    ];
    return PageList(
      side: wide ? [const SizedBox(height: Gap.m), ...urgent] : [...urgent, ...rest],
      children: [
      TabHeader(gym, sub: '${niceWeekday(today)}, ${niceDay(today)}'),
      if (s.isOwner) _Collected(today) else HeroBlock(child: Figure('${now.length}', now.length == 1 ? 'member in today' : 'members in today', size: 72, color: c.onHero)),
      const SizedBox(height: Gap.m),
      TilePair(
        s.isOwner ? tile(2, Icons.login_rounded, now.length, 'in today', () => _visitors(context, now)) : tile(2, Icons.groups_rounded, active, 'active members', () => ref.read(tabProvider.notifier).go(1)),
        tile(1, Icons.hourglass_bottom_rounded, soon, 'due in 7 days', () => ref.read(tabProvider.notifier).go(1)),
      ),
      const SizedBox(height: Gap.m),
      Row(children: [
        Expanded(
          child: FilledButton.icon(
            style: FilledButton.styleFrom(backgroundColor: c.dark ? c.sunken : c.scan, foregroundColor: c.dark ? c.ink : c.onScan, padding: const EdgeInsets.symmetric(horizontal: 12)),
            onPressed: () => showSheet<void>(context, title: 'Check in by name', child: const _PickMember()),
            icon: const Icon(Icons.how_to_reg_rounded),
            label: const Text('Check in'),
          ),
        ),
        const SizedBox(width: Gap.m),
        Expanded(
          child: FilledButton.icon(
            style: FilledButton.styleFrom(backgroundColor: c.dark ? c.sunken : c.nav, foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(horizontal: 12)),
            onPressed: () => showMemberForm(context),
            icon: const Icon(Icons.person_add_alt_1_rounded),
            label: const Text('Add member'),
          ),
        ),
      ]),
        if (wide) ...rest,
    ]);
  }

  void _visitors(BuildContext context, List<Doc> now) => showSheet<void>(context, title: '${now.length} in today', child: now.isEmpty ? Text('No check-ins yet.', style: context.t.bodyMedium) : _VisitorList(now));
}

class _VisitorList extends StatelessWidget {
  const _VisitorList(this.visits);
  final List<Doc> visits;
  @override
  Widget build(BuildContext context) => RowGroup(children: [
        for (final v in visits)
          Row2(
            leading: Monogram(v.data.str('memberName')),
            title: v.data.str('memberName'),
            sub: '${v.data.time('at') == null ? '' : niceTime(v.data.time('at')!)}${v.data.str('via') == 'self' ? ', scanned in' : ', at the desk'}',
            onTap: () => push(context, MemberScreen(v.data.str('memberId'))),
          ),
      ]);
}

/// This month's money with the last six months beside it.
class _Collected extends ConsumerWidget {
  const _Collected(this.today);
  final DateTime today;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.c, payments = ref.watch(paymentsProvider).value ?? const <Payment>[];
    num income(int back) {
      final month = dayKey(addMonths(DateTime(today.year, today.month), -back)).substring(0, 7);
      return payments.where((p) => p.confirmed && p.date.startsWith(month)).fold(0, (a, p) => a + p.amount);
    }

    final months = [for (var b = 5; b >= 0; b--) income(b)], top = months.reduce((a, b) => b > a ? b : a);
    return Semantics(
      button: true,
      child: GestureDetector(
        onTap: () => ref.read(tabProvider.notifier).go(2),
        child: HeroBlock(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Collected in ${DateFormat('MMMM').format(today)}', style: context.t.titleSmall?.copyWith(color: c.onHero)),
            const SizedBox(height: 4),
            FittedBox(fit: BoxFit.scaleDown, child: Text(money(months.last), style: context.display(64, color: c.onHero))),
            const SizedBox(height: Gap.l),
            Semantics(
              label: 'Last six months: ${months.map(money).join(', ')}',
              child: ExcludeSemantics(
                child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
                  for (var i = 0; i < 6; i++) ...[
                    if (i > 0) const SizedBox(width: 6),
                    Expanded(
                      child: Column(children: [
                        Container(height: 8 + (top == 0 ? 0 : 46 * months[i] / top), decoration: BoxDecoration(color: i == 5 ? c.pop : c.onHero.withValues(alpha: .34), borderRadius: BorderRadius.circular(7))),
                        const SizedBox(height: 4),
                        Text(DateFormat('MMM').format(addMonths(DateTime(today.year, today.month), i - 5)), textScaler: TextScaler.noScaling, style: context.t.labelSmall?.copyWith(color: c.onHero)),
                      ]),
                    ),
                  ],
                ]),
              ),
            ),
          ]),
        ),
      ),
    );
  }
}

typedef _Job = ({String id, String name, String title, String body, String yes, Future<void> Function() onYes, String no, Future<void> Function() onNo});

/// Jobs waiting for a decision, one at a time, with the answer on the card.
class _NeedsYou extends ConsumerStatefulWidget {
  const _NeedsYou();
  @override
  ConsumerState<_NeedsYou> createState() => _NeedsYouState();
}

class _NeedsYouState extends ConsumerState<_NeedsYou> {
  int _at = 0;
  bool _busy = false;

  Future<void> _run(Future<void> Function() job) async {
    setState(() => _busy = true);
    try {
      await job();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c, s = ref.watch(sessionProvider), today = dayKey(ref.watch(todayProvider));
    final gym = ref.read(gymActionsProvider);
    final jobs = <_Job>[
      if (s.isOwner)
        for (final p in (ref.watch(paymentsProvider).value ?? const <Payment>[]).where((p) => !p.confirmed))
          (
            id: p.id, name: p.memberName, title: '${p.memberName} paid ${money(p.amount)}', body: 'Reference ${p.ref}, ${p.note}. Found it in your bank or UPI app? Confirming updates their dates.',
            yes: 'Confirm', onYes: () => confirmReported(context, ref, p),
            no: 'Not received', onNo: () async {
              if (await confirm(context, title: 'Reject this payment?', body: 'The report from ${p.memberName} is removed and their dates stay as they are.', action: 'Reject') && context.mounted) await attempt(context, () => gym.delete('payments', p.id), done: 'Report rejected');
            },
          ),
      for (final r in ref.watch(requestsProvider).value ?? const <Doc>[])
        (id: r.id, name: r.data.str('name', '?'), title: '${r.data.str('name')} wants to join', body: '${r.data.str('phone')}. They entered your gym code and are waiting for you.', yes: 'Review', onYes: () => showRequest(context, r), no: 'Call', onNo: () => call(context, r.data.str('phone'))),
      for (final l in (ref.watch(leadsProvider).value ?? const <Doc>[]).where((l) => l.data.str('status') == 'open' && l.data.str('followUp').compareTo(today) <= 0))
        (
          id: l.id, name: l.data.str('name', '?'), title: 'Call ${l.data.str('name')} back', body: l.data.str('note').isEmpty ? 'They asked about joining.' : l.data.str('note'),
          yes: 'Call', onYes: () => call(context, l.data.str('phone')), no: 'Open', onNo: () async { await push(context, const LeadsScreen()); },
        ),
    ];
    if (jobs.isEmpty) return const SizedBox();
    final at = _at % jobs.length, job = jobs[at];
    final paper = c.dark && !c.web ? const Color(0xFFF6EFEF) : c.surface, ink = c.dark && !c.web ? const Color(0xFF1A0F10) : c.ink;
    return Padding(
      padding: const EdgeInsets.only(top: Gap.xl),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          Expanded(child: Semantics(header: true, child: Text('Needs you now', style: context.t.titleLarge))),
          if (jobs.length > 1) TextButton(onPressed: () => setState(() => _at = at + 1), child: Text('${at + 1} of ${jobs.length}, next')) else const SizedBox(height: 48),
        ]),
        Material(
          key: ValueKey(job.id),
          color: paper,
          borderRadius: BorderRadius.circular(Corner.tile),
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Row(children: [
                ExcludeSemantics(
                  child: CircleAvatar(radius: 24, backgroundColor: ink, child: Text(job.name.characters.first.toUpperCase(), textScaler: TextScaler.noScaling, style: context.t.titleMedium?.copyWith(color: paper))),
                ),
                const SizedBox(width: Gap.m),
                Expanded(child: Text(job.title, style: context.t.titleMedium?.copyWith(color: ink))),
              ]),
              const SizedBox(height: Gap.m),
              Text(job.body, style: context.t.bodyMedium?.copyWith(color: ink)),
              const SizedBox(height: Gap.l),
              Row(children: [
                Expanded(child: OutlinedButton(style: OutlinedButton.styleFrom(foregroundColor: ink, backgroundColor: ink.withValues(alpha: .09), side: BorderSide.none, padding: const EdgeInsets.symmetric(horizontal: 10)), onPressed: _busy ? null : () => _run(job.onNo), child: Text(job.no, textAlign: TextAlign.center))),
                const SizedBox(width: Gap.m),
                Expanded(child: FilledButton(onPressed: _busy ? null : () => _run(job.onYes), child: Text(job.yes, textAlign: TextAlign.center))),
              ]),
            ]),
          ),
        ),
      ]),
    );
  }
}

/// Opens the camera for a member's own code. Used by the centre button.
void scanMember(BuildContext context, WidgetRef ref) {
  final s = ref.read(sessionProvider);
  push(
    context,
    ScanScreen(
      title: 'Scan member code', hint: 'Members show this code from their gym card.', sample: s.demo ? GymCode.member(s.gymId, 'm1') : null,
      onCode: (raw) async {
        final id = GymCode.memberIn(raw, s.gymId);
        final m = id == null ? null : ref.read(memberProvider(id));
        return m == null ? 'That code does not belong to a member here.' : checkInMember(ref, m);
      },
    ),
  );
}

/// Checks a member in and returns what the desk should know about them.
Future<String> checkInMember(WidgetRef ref, Member m) async {
  final standing = m.standing();
  try {
    final fresh = await ref.read(gymActionsProvider).checkIn(memberId: m.id, name: m.name);
    final note = switch (standing) {
      Standing.expired => ' Their membership ended ${dayPhrase(parseDay(m.endsOn)!)}.',
      Standing.frozen => ' Their membership is on hold.',
      Standing.none => ' They have no plan yet.',
      _ when m.due > 0 => ' ${money(m.due)} is due.',
      _ => '',
    };
    return '${m.name} is ${fresh ? 'checked in' : 'already checked in'}.$note';
  } catch (e) {
    return SessionController.explain(e);
  }
}

class _PickMember extends ConsumerStatefulWidget {
  const _PickMember();
  @override
  ConsumerState<_PickMember> createState() => _PickMemberState();
}

class _PickMemberState extends ConsumerState<_PickMember> {
  String _q = '';
  String? _message;

  @override
  Widget build(BuildContext context) {
    final found = searchMembers(ref.watch(membersProvider).value ?? const [], _q).take(8).toList();
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      TextField(autofocus: true, onChanged: (v) => setState(() => _q = v), decoration: const InputDecoration(hintText: 'Name or phone number', prefixIcon: Icon(Icons.search_rounded))),
      const SizedBox(height: Gap.m),
      if (_message != null) Padding(padding: const EdgeInsets.only(bottom: Gap.m), child: Semantics(liveRegion: true, child: Text(_message!, style: context.t.titleMedium))),
      if (found.isEmpty) Text('No member matches.', style: context.t.bodySmall),
      if (found.isNotEmpty)
        RowGroup(children: [
          for (final m in found)
            Row2(title: m.name, sub: m.phone, trailing: Tag.standing(context, m.standing()), onTap: () async {
              final out = await checkInMember(ref, m);
              if (mounted) setState(() => _message = out);
            }),
        ]),
    ]);
  }
}

class _DueRow extends ConsumerWidget {
  const _DueRow(this.m);
  final Member m;
  @override
  Widget build(BuildContext context, WidgetRef ref) => Row2(
        leading: Monogram(m.name),
        title: m.name,
        sub: '${m.standing() == Standing.expired ? 'Ended' : 'Ends'} ${dayPhrase(parseDay(m.endsOn)!)}, ${m.planName}',
        onTap: () => push(context, MemberScreen(m.id)),
        trailing: IconButton.outlined(
          tooltip: 'Remind ${m.name} on WhatsApp',
          icon: const Icon(Icons.chat_outlined),
          onPressed: () => whatsapp(context, m.phone, reminder(m, ref.read(gymProvider).value)),
        ),
      );
}

String reminder(Member m, Gym? gym) {
  final name = gym?.name ?? 'the gym', end = parseDay(m.endsOn);
  final when = end == null ? '' : m.standing() == Standing.expired ? 'ended on ${niceDate(end)}' : 'ends on ${niceDate(end)}';
  final pay = gym != null && gym.upiId.isNotEmpty ? ' You can pay by UPI from the GymPro app or to ${gym.upiId}.' : '';
  return 'Hi ${m.name.split(' ').first}, your ${m.planName.toLowerCase()} membership at $name $when.${m.due > 0 ? ' ${money(m.due)} is also due.' : ''} Would you like to renew?$pay';
}

class _BusyHours extends StatelessWidget {
  const _BusyHours(this.visits, this.today);
  final List<Doc> visits;
  final DateTime today;
  @override
  Widget build(BuildContext context) {
    final byHour = <int, int>{};
    for (final v in visits) {
      final at = v.data.time('at');
      if (at != null) byHour[at.hour] = (byHour[at.hour] ?? 0) + 1;
    }
    if (byHour.isEmpty) return const SizedBox();
    final hours = byHour.keys.toList()..sort();
    final top = byHour.entries.reduce((a, b) => b.value > a.value ? b : a).key;
    String label(int h) => niceTime(DateTime(2000, 1, 1, h)).replaceAll(':00', '');
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text('Busiest from ${label(top)} to ${label((top + 1) % 24)}', style: context.t.bodySmall),
      const SizedBox(height: Gap.m),
      ColumnChart(
        name: 'Check-ins by hour', highlight: top - hours.first,
        points: [for (var h = hours.first; h <= hours.last; h++) Point(label(h), (byHour[h] ?? 0).toDouble())],
        format: (v) => '${v.round()} check-ins', axis: (v) => '${v.round()}', labelEvery: hours.last - hours.first > 7 ? 3 : 1,
      ),
    ]);
  }
}
