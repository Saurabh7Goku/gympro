import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/dates.dart';
import '../../core/doc_store.dart';
import '../../data/actions.dart';
import '../../data/providers.dart';
import '../../data/session.dart';
import '../../logic/membership.dart';
import '../../models/models.dart';
import '../../theme/app_theme.dart';
import '../../ui/kit.dart';
import '../member/progress_tab.dart';
import '../shared/gym_parts.dart';
import 'desk_tab.dart';

Iterable<Member> searchMembers(List<Member> all, String q) {
  final words = q.toLowerCase().trim();
  final digits = words.replaceAll(RegExp(r'\D'), '');
  return all.where((m) => words.isEmpty || m.name.toLowerCase().contains(words) || (digits.length > 2 && m.phone.replaceAll(RegExp(r'\D'), '').contains(digits)));
}

class MemberScreen extends ConsumerWidget {
  const MemberScreen(this.id, {super.key});
  final String id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(sessionProvider);
    final m = ref.watch(memberProvider(id));
    if (m == null) return Scaffold(appBar: AppBar(), body: const PageList(children: [Empty(icon: Icons.person_off_outlined, title: 'Member not found', body: 'They may have been removed.')]));
    final gym = ref.read(gymActionsProvider);
    final visits = ref.watch(memberVisitsProvider(id)).value ?? const <Doc>[];
    final month = dayKey(ref.watch(todayProvider)).substring(0, 7);
    final end = parseDay(m.endsOn);
    final programs = ref.watch(allProgramsProvider), diets = ref.watch(dietsProvider).value ?? const <DietPlan>[], staff = ref.watch(staffProvider).value ?? const <Doc>[];
    String? nameOf<T>(Iterable<T> all, bool Function(T) test, String Function(T) name) => all.where(test).map(name).firstOrNull;
    return Scaffold(
      appBar: AppBar(actions: [
        IconButton(tooltip: 'Edit details', onPressed: () => showMemberForm(context, m), icon: const Icon(Icons.edit_outlined)),
        if (s.isOwner)
          PopupMenuButton<String>(
            tooltip: 'More options',
            onSelected: (v) => v == 'freeze' ? _freeze(context, gym, m) : _remove(context, gym, m),
            itemBuilder: (_) => [
              PopupMenuItem(value: 'freeze', child: Text(m.frozen ? 'Resume membership' : 'Put on hold')),
              const PopupMenuItem(value: 'remove', child: Text('Remove member')),
            ],
          ),
      ]),
      body: PageList(children: [
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Monogram(m.name, size: 60),
          const SizedBox(width: Gap.l),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(m.name, style: context.t.headlineLarge),
              Text('${m.phone}${parseDay(m.joinedOn) == null ? '' : ', joined ${niceDate(parseDay(m.joinedOn)!)}'}', style: context.t.bodySmall),
            ]),
          ),
        ]),
        const SizedBox(height: Gap.l),
        Wrap(spacing: Gap.s, runSpacing: Gap.s, children: [
          FilledButton(
            onPressed: () async {
              final out = await checkInMember(ref, m);
              if (context.mounted) say(context, out);
            },
            child: const Text('Check in'),
          ),
          OutlinedButton.icon(onPressed: () => call(context, m.phone), icon: const Icon(Icons.call_outlined), label: const Text('Call')),
          OutlinedButton.icon(onPressed: () => whatsapp(context, m.phone, m.standing() == Standing.active ? 'Hi ${m.name.split(' ').first}, ' : reminder(m, ref.read(gymProvider).value)), icon: const Icon(Icons.chat_outlined), label: const Text('WhatsApp')),
        ]),
        Section('Membership', children: [
          Panel(
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Row(children: [Expanded(child: Text(m.planName.isEmpty ? 'No plan yet' : m.planName, style: context.t.titleLarge)), Tag.standing(context, m.standing())]),
              if (end != null) Text(m.frozen ? '${m.data.whole('daysLeft')} days are saved for when they return' : '${m.standing() == Standing.expired ? 'Ended' : 'Runs to'} ${niceDate(end)}', style: context.t.bodyMedium),
              if (m.due > 0) Padding(padding: const EdgeInsets.only(top: Gap.xs), child: Text('${money(m.due)} still to pay', style: context.t.titleSmall?.copyWith(color: context.c.red))),
              if (s.isOwner) ...[
                const SizedBox(height: Gap.l),
                Wrap(spacing: Gap.s, runSpacing: Gap.s, children: [
                  FilledButton(onPressed: () => showRenew(context, m), child: Text(m.planId == null ? 'Start a plan' : 'Renew')),
                  if (m.due > 0) OutlinedButton(onPressed: () => _collect(context, gym, m), child: const Text('Collect balance')),
                ]),
              ],
            ]),
          ),
        ]),
        Section('Coaching', children: [
          RowGroup(children: [
            Row2(title: 'Program', sub: nameOf(programs, (p) => p.id == m.programId, (p) => p.name) ?? 'Not assigned',
                onTap: () => _assign(context, gym, m, 'programId', 'Assign a program', {for (final p in programs) p.id: p.name}, m.programId)),
            Row2(title: 'Diet plan', sub: nameOf(diets, (d) => d.id == m.dietId, (d) => d.name) ?? 'Not assigned',
                onTap: () => _assign(context, gym, m, 'dietId', 'Assign a diet plan', {for (final d in diets) d.id: d.name}, m.dietId)),
            Row2(title: 'Trainer', sub: nameOf(staff, (t) => t.id == m.trainerUid, (t) => t.data.str('name')) ?? 'Not assigned',
                onTap: () => _assign(context, gym, m, 'trainerUid', 'Assign a trainer', {for (final t in staff) t.id: t.data.str('name')}, m.trainerUid)),
          ]),
          if (m.notes.isNotEmpty) Padding(padding: const EdgeInsets.only(top: Gap.m), child: Panel(color: context.c.yellowTint, child: Text(m.notes, style: context.t.bodyMedium))),
        ]),
        Section('Training', children: [
          if (m.uid == null)
            Text('${m.name.split(' ').first} has not joined the app. Share the gym code from More and approve their request to link them.', style: context.t.bodySmall)
          else
            _Shared(m.uid!),
        ]),
        Section('Visits', children: [
          Text(
            visits.isEmpty ? 'No visits recorded.' : '${visits.where((v) => v.data.str('date').startsWith(month)).length} this month. Last visit ${dayPhrase(parseDay(visits.first.data.str('date'))!)}.',
            style: context.t.bodyLarge,
          ),
        ]),
        if (s.isOwner) _Payments(id),
      ]),
    );
  }

  Future<void> _freeze(BuildContext context, GymActions gym, Member m) async {
    if (!m.frozen && !await confirm(context, title: 'Put ${m.name} on hold?', body: 'Their remaining days are saved and start again when you resume.', action: 'Put on hold', danger: false)) return;
    if (context.mounted) await attempt(context, () => gym.setFrozen(m, !m.frozen), done: m.frozen ? 'Membership resumed' : 'Membership on hold');
  }

  Future<void> _remove(BuildContext context, GymActions gym, Member m) async {
    if (!await confirm(context, title: 'Remove ${m.name}?', body: 'They lose access to your gym in the app. Their past payments stay in your records. This cannot be undone.', action: 'Remove member') || !context.mounted) return;
    if (await attempt(context, () => gym.removeMember(m), done: '${m.name} removed') && context.mounted) Navigator.pop(context);
  }

  Future<void> _assign(BuildContext context, GymActions gym, Member m, String field, String title, Map<String, String> options, String? now) => showSheet<void>(
        context,
        title: title,
        child: Builder(builder: (context) {
          Future<void> pick(String? v) async {
            if (await attempt(context, () => gym.updateMember(m.id, {field: v}), done: 'Saved') && context.mounted) Navigator.pop(context);
          }

          return RowGroup(children: [
            Row2(title: 'None', trailing: now == null ? const Icon(Icons.check_rounded) : const SizedBox(), onTap: () => pick(null)),
            for (final o in options.entries) Row2(title: o.value, trailing: o.key == now ? const Icon(Icons.check_rounded) : const SizedBox(), onTap: () => pick(o.key)),
          ]);
        }),
      );

  Future<void> _collect(BuildContext context, GymActions gym, Member m) async {
    final amount = TextEditingController(text: '${m.due}');
    final form = GlobalKey<FormState>();
    var method = paymentMethods.first;
    await showSheet<void>(context, title: 'Collect balance', about: '${money(m.due)} is due.', child: StatefulBuilder(builder: (context, rebuild) => Form(
          key: form,
          child: Column(children: [
            Field('Amount received', amount, number: true, required: true, validate: (s) => num.parse(s) <= 0 || num.parse(s) > m.due ? 'Enter up to ${money(m.due)}' : null),
            Choice<String>(label: 'Paid by', options: {for (final p in paymentMethods) p: p}, value: method, onChanged: (v) => rebuild(() => method = v)),
            BusyButton('Save payment', () async {
              if (form.currentState!.validate() && await attempt(context, () => gym.collectBalance(m, num.parse(amount.text), method), done: 'Payment saved') && context.mounted) Navigator.pop(context);
            }),
          ]),
        )));
  }
}

class _Shared extends ConsumerWidget {
  const _Shared(this.uid);
  final String uid;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final w = ref.watch(sharedWorkoutsProvider(uid));
    if (w.hasError && !w.hasValue) return Text('This member keeps their training private.', style: context.t.bodySmall);
    return Live(w, (list) => list.isEmpty
        ? Text('No workouts logged yet.', style: context.t.bodySmall)
        : RowGroup(children: [
            for (final x in list.take(6))
              Row2(title: x.name, sub: '${relativeDay(x.startedAt)}, ${x.minutes} min${x.doneSets > 0 ? ', ${x.doneSets} sets' : ''}', onTap: () => push(context, WorkoutDetail(x, mine: false))),
          ]));
  }
}

class _Payments extends ConsumerWidget {
  const _Payments(this.id);
  final String id;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final list = ref.watch(memberPaymentsProvider(id)).value ?? const <Payment>[];
    return Section('Payments', children: [
      if (list.isEmpty) Text('None recorded.', style: context.t.bodySmall),
      if (list.isNotEmpty)
        RowGroup(children: [
          for (final p in list.take(12))
            Row2(title: money(p.amount), sub: '${p.note}, ${p.method}, ${parseDay(p.date) == null ? '' : niceDate(parseDay(p.date)!)}',
                trailing: p.confirmed ? null : Tag('To confirm', ink: context.c.yellowInk, fill: context.c.yellowTint)),
        ]),
    ]);
  }
}

Future<void> showRenew(BuildContext context, Member m) => showSheet<void>(context, title: m.planId == null ? 'Start a plan for ${m.name}' : 'Renew ${m.name}', child: _Renew(m));

class _Renew extends ConsumerStatefulWidget {
  const _Renew(this.m);
  final Member m;
  @override
  ConsumerState<_Renew> createState() => _RenewState();
}

class _RenewState extends ConsumerState<_Renew> {
  final _form = GlobalKey<FormState>();
  final _paid = TextEditingController();
  MembershipPlan? _plan;
  String _method = paymentMethods.first;

  void _pick(MembershipPlan p) {
    _plan = p;
    _paid.text = '${p.price}';
  }

  @override
  void dispose() {
    _paid.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final plans = ref.watch(plansProvider).value ?? const <MembershipPlan>[];
    if (plans.isEmpty) return const Empty(icon: Icons.sell_outlined, title: 'No plans yet', body: 'Add a membership plan under Money first.');
    if (_plan == null) _pick(plans.where((p) => p.id == widget.m.planId).firstOrNull ?? plans.first);
    final plan = _plan!, r = renewal(endsOn: widget.m.endsOnFrom(DateTime.now()), months: plan.months);
    final left = widget.m.due + plan.price - (num.tryParse(_paid.text) ?? 0);
    return Form(
      key: _form,
      onChanged: () => setState(() {}),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Choice<String>(label: 'Plan', value: plan.id, options: {for (final p in plans) p.id: '${p.name}, ${money(p.price)}'}, onChanged: (v) => setState(() => _pick(plans.firstWhere((p) => p.id == v)))),
        Field('Amount received', _paid, number: true, required: true, helper: left > 0 ? '${money(left)} will stay due' : 'Paid in full', validate: (s) => num.parse(s) > widget.m.due + plan.price ? 'This is more than ${money(widget.m.due + plan.price)}' : null),
        Choice<String>(label: 'Paid by', options: {for (final p in paymentMethods) p: p}, value: _method, onChanged: (v) => setState(() => _method = v)),
        Text('Runs from ${niceDate(parseDay(r.startsOn)!)} to ${niceDate(parseDay(r.endsOn)!)}', style: context.t.titleMedium),
        const SizedBox(height: Gap.l),
        BusyButton('Save membership', () async {
          if (!_form.currentState!.validate()) return;
          if (await attempt(context, () => ref.read(gymActionsProvider).renew(widget.m, plan, paid: num.parse(_paid.text), method: _method), done: '${widget.m.name} is set until ${niceDate(parseDay(r.endsOn)!)}') && context.mounted) Navigator.pop(context);
        }),
      ]),
    );
  }
}

Future<void> showMemberForm(BuildContext context, [Member? m]) => showSheet<void>(context, title: m == null ? 'Add member' : 'Edit details', child: _MemberForm(m));

class _MemberForm extends ConsumerStatefulWidget {
  const _MemberForm(this.m);
  final Member? m;
  @override
  ConsumerState<_MemberForm> createState() => _MemberFormState();
}

class _MemberFormState extends ConsumerState<_MemberForm> {
  final _form = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.m?.name), _phone = TextEditingController(text: widget.m?.phone), _notes = TextEditingController(text: widget.m?.notes);

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _notes.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    final gym = ref.read(gymActionsProvider), m = widget.m;
    String? id;
    final ok = await attempt(context, () async {
      if (m == null) {
        id = await gym.addMember(name: _name.text, phone: _phone.text, notes: _notes.text);
      } else {
        await gym.updateMember(m.id, {'name': _name.text.trim(), 'phone': _phone.text.trim(), 'notes': _notes.text.trim()});
      }
    }, done: m == null ? 'Member added' : 'Details saved');
    if (!ok || !mounted) return;
    final nav = Navigator.of(context)..pop();
    if (id != null) nav.push(MaterialPageRoute<void>(builder: (_) => MemberScreen(id!)));
  }

  @override
  Widget build(BuildContext context) {
    final others = [for (final o in ref.watch(membersProvider).value ?? const <Member>[]) if (o.id != widget.m?.id) o];
    return Form(
      key: _form,
      child: Column(children: [
        Field('Full name', _name, required: true, caps: TextCapitalization.words),
        Field('Phone number', _phone, required: true, keyboard: TextInputType.phone,
            validate: (s) => whatsappNumber(s) == null ? 'Enter a full phone number' : switch (others.where((o) => samePhone(o.phone, s)).firstOrNull) { final o? => '${o.name} already uses this number', _ => null }),
        Field('Notes for staff', _notes, lines: 3, hint: 'Injuries, goals, preferred time', helper: widget.m?.uid == null ? null : 'The member can see this on their record.'),
        BusyButton(widget.m == null ? 'Add member' : 'Save details', _save),
      ]),
    );
  }
}

/// Someone entered the gym code. Link them to an existing record if the
/// phone number matches, otherwise create one.
Future<void> showRequest(BuildContext context, Doc r) => showSheet<void>(context, title: '${r.data.str('name')} wants to join', about: '${r.data.str('phone')}, ${r.data.str('email')}', child: _Request(r));

class _Request extends ConsumerStatefulWidget {
  const _Request(this.r);
  final Doc r;
  @override
  ConsumerState<_Request> createState() => _RequestState();
}

class _RequestState extends ConsumerState<_Request> {
  bool _link = true;

  Future<void> _do(Future<void> Function() run, String done) async {
    if (await attempt(context, run, done: done) && mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final gym = ref.read(gymActionsProvider), r = widget.r, name = r.data.str('name');
    final match = (ref.watch(membersProvider).value ?? const <Member>[]).where((m) => m.uid == null && samePhone(m.phone, r.data.str('phone'))).firstOrNull;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      if (match != null)
        Padding(
          padding: const EdgeInsets.only(bottom: Gap.l),
          child: Panel(
            padding: const EdgeInsets.symmetric(vertical: Gap.xs),
            child: SwitchListTile(title: Text('Link to ${match.name}'), subtitle: const Text('Same phone number. Keeps their plan, visits and payments.'), value: _link, onChanged: (v) => setState(() => _link = v)),
          ),
        ),
      BusyButton('Approve as member', () => _do(() => gym.approve(r, existing: _link ? match : null), '$name can now use the app')),
      if (ref.watch(sessionProvider).isOwner) ...[
        const SizedBox(height: Gap.s),
        OutlinedButton(
          onPressed: () async {
            if (await confirm(context, title: 'Make $name a trainer?', body: 'Trainers can see and edit members, programs, diets and classes. They cannot see money.', action: 'Make trainer', danger: false)) await _do(() => gym.approve(r, role: Role.trainer), '$name is now a trainer');
          },
          child: const Text('Approve as trainer'),
        ),
      ],
      TextButton(onPressed: () => _do(() => gym.delete('requests', r.id), 'Request declined'), child: const Text('Decline')),
    ]);
  }
}
