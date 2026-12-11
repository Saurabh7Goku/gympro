import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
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
import '../../ui/look.dart';
import '../shared/gym_parts.dart';
import '../shared/scan_screen.dart';

class MyGymScreen extends ConsumerWidget {
  const MyGymScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(sessionProvider);
    final gym = ref.watch(gymProvider).value;
    final member = ref.watch(myMemberProvider).value;
    final today = dayKey(ref.watch(todayProvider));
    final now = DateTime.now();
    final classes = upcoming(ref.watch(classesProvider).value ?? const [], now);
    final bookings = ref.watch(bookingsProvider).value ?? const <Doc>[];
    final running = [for (final c in ref.watch(challengesProvider).value ?? const <Doc>[]) if (c.data.str('endsOn').compareTo(today) >= 0) c];
    final here = member == null ? false : (ref.watch(memberVisitsProvider(member.id)).value ?? const <Doc>[]).any((v) => v.data.str('date') == today);
    return Scaffold(appBar: AppBar(), body: PageList(children: [
      Text(gym?.name ?? 'My gym', style: context.t.headlineLarge),
      if (gym?.hours.isNotEmpty ?? false) Padding(padding: const EdgeInsets.only(top: 4), child: Text(gym!.hours, style: context.t.bodyMedium?.copyWith(color: context.c.muted))),
      const SizedBox(height: Gap.l),
      if (member != null) _Card(member, gym, here: here),
      const SizedBox(height: Gap.l),
      if (member != null)
        FilledButton.icon(
          onPressed: here ? null : () => scanAtGym(context, ref),
          icon: Icon(here ? Icons.check_rounded : Icons.qr_code_scanner_rounded),
          label: Text(here ? 'Checked in today' : 'Check in'),
        ),
      if (running.isNotEmpty)
        Section('Challenges', children: [
          RowGroup(children: [
            for (final c in running)
              Row2(title: c.data.str('title'), sub: 'Until ${niceDay(parseDay(c.data.str('endsOn'))!)}',
                  onTap: () => push(context, ChallengeScreen(c))),
          ]),
        ]),
      if (classes.isNotEmpty)
        Section('Classes this week', children: [RowGroup(children: [for (final c in classes) _ClassRow(c.doc, c.at, bookings)])]),
      Section('Your account', children: [
        RowGroup(children: [
          Row2(title: 'Fees and payments', sub: member == null ? null : member.due > 0 ? '${money(member.due)} to pay' : 'Nothing to pay', onTap: () => push(context, const PayScreen())),
          Row2(title: 'Notices', sub: '${ref.watch(noticesProvider).value?.length ?? 0} from your gym', onTap: () => push(context, const NoticesScreen())),
        ]),
      ]),
      if (gym != null && (gym.phone.isNotEmpty || gym.address.isNotEmpty))
        Section('Contact', children: [
          if (gym.address.isNotEmpty) Padding(padding: const EdgeInsets.only(bottom: Gap.m), child: Text(gym.address, style: context.t.bodyLarge)),
          if (gym.phone.isNotEmpty)
            Wrap(spacing: Gap.s, runSpacing: Gap.s, children: [
              OutlinedButton.icon(onPressed: () => call(context, gym.phone), icon: const Icon(Icons.call_outlined), label: const Text('Call')),
              OutlinedButton.icon(onPressed: () => whatsapp(context, gym.phone, 'Hi, this is ${s.name}.'), icon: const Icon(Icons.chat_outlined), label: const Text('WhatsApp')),
            ]),
        ]),
    ]));
  }
}

/// Opens the camera for the code at the front desk. Used by the centre button.
void scanAtGym(BuildContext context, WidgetRef ref) {
  final s = ref.read(sessionProvider), m = ref.read(myMemberProvider).value;
  if (m == null) return say(context, 'Your gym has not added you as a member yet.');
  push(
        context,
        ScanScreen(
          title: 'Check in',
          hint: 'Point the camera at the GymPro code at the front desk.',
          sample: s.demo ? GymCode.poster(s.gymId) : null,
          onCode: (raw) async {
            if (!GymCode.isPoster(raw, s.gymId)) return 'That is not your gym\'s check-in code.';
            try {
              await ref.read(gymActionsProvider).checkIn(memberId: m.id, name: m.name, via: 'self');
            } catch (e) {
              return SessionController.explain(e);
            }
            if (context.mounted) say(context, 'Checked in. Have a good session.');
            return null;
          },
        ),
      );
}

class ChallengeScreen extends ConsumerWidget {
  const ChallengeScreen(this.challenge, {super.key});
  final Doc challenge;
  @override
  Widget build(BuildContext context, WidgetRef ref) => Scaffold(
        appBar: AppBar(),
        body: PageList(children: [Text(challenge.data.str('title'), style: context.t.headlineLarge), const SizedBox(height: 4), Leaderboard(challenge, me: ref.watch(sessionProvider).memberId)]),
      );
}

class _Card extends StatelessWidget {
  const _Card(this.member, this.gym, {required this.here});
  final Member member;
  final Gym? gym;
  final bool here;

  @override
  Widget build(BuildContext context) {
    final white = context.c.onHero;
    final end = parseDay(member.endsOn);
    final line = switch (member.standing()) {
      Standing.active || Standing.dueSoon => 'Until ${niceDate(end!)}',
      Standing.expired => 'Ended ${niceDate(end!)}',
      Standing.frozen => 'On hold',
      Standing.none => 'No plan yet. Ask the front desk.',
    };
    return Semantics(
      container: true,
      child: HeroBlock(
        child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(member.name, style: context.t.headlineMedium?.copyWith(color: white)),
              const SizedBox(height: Gap.l),
              if (member.planName.isNotEmpty) Text('${member.planName} membership', style: context.t.titleMedium?.copyWith(color: white)),
              Text(line, style: context.t.bodyMedium?.copyWith(color: white)),
              const SizedBox(height: Gap.m),
              Tag.standing(context, member.standing()),
            ]),
          ),
          const SizedBox(width: Gap.l),
          if (gym != null) CodeBox(GymCode.member(gym!.id, member.id), size: 92, label: 'Your member code. Show it at the desk.'),
        ]),
      ),
    );
  }
}

class _ClassRow extends ConsumerWidget {
  const _ClassRow(this.c, this.at, this.bookings);
  final Doc c;
  final DateTime at;
  final List<Doc> bookings;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final me = ref.watch(sessionProvider).memberId;
    final day = dayKey(at), id = '${c.id}_${day}_$me';
    final booked = [for (final b in bookings) if (b.data.str('classId') == c.id && b.data.str('date') == day) b];
    final mine = booked.any((b) => b.id == id), left = c.data.whole('spots') - booked.length;
    final gym = ref.read(gymActionsProvider);
    return Row2(
      title: c.data.str('name'),
      sub: '${relativeDay(at) == niceDay(at) ? niceWeekday(at) : relativeDay(at)} ${niceTime(at)}, ${c.data.str('coach')}. ${mine ? 'You are booked' : left <= 0 ? 'Full' : '$left ${left == 1 ? 'spot' : 'spots'} left'}',
      trailing: mine
          ? TextButton(onPressed: () => attempt(context, () => gym.delete('bookings', id), done: 'Booking cancelled'), child: const Text('Cancel'))
          : OutlinedButton(
              style: OutlinedButton.styleFrom(minimumSize: const Size(64, 48)),
              onPressed: left <= 0 || me == null ? null : () => attempt(context, () => gym.save('bookings', id, {'classId': c.id, 'date': day, 'memberId': me}), done: 'Booked for ${niceWeekday(at)}'),
              child: const Text('Book'),
            ),
    );
  }
}

class NoticesScreen extends ConsumerWidget {
  const NoticesScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) => Scaffold(
        appBar: AppBar(title: const Text('Notices')),
        body: PageList(children: [
          Live(ref.watch(noticesProvider), (list) => list.isEmpty
              ? const Empty(icon: Icons.campaign_outlined, title: 'No notices', body: 'News from your gym appears here.')
              : Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  for (final n in list) ...[
                    Text(n.data.str('title'), style: context.t.titleLarge),
                    if (n.data.time('at') case final at?) Text(relativeDay(at), style: context.t.bodySmall),
                    const SizedBox(height: Gap.xs),
                    Text(n.data.str('body'), style: context.t.bodyLarge),
                    const Divider(height: Gap.xxl),
                  ],
                ])),
        ]),
      );
}

/// Pays the gym directly by UPI. The app never holds money; the member enters
/// the reference and the owner confirms it.
class PayScreen extends ConsumerStatefulWidget {
  const PayScreen({super.key});
  @override
  ConsumerState<PayScreen> createState() => _PayScreenState();
}

class _PayScreenState extends ConsumerState<PayScreen> {
  final _form = GlobalKey<FormState>();
  final _ref = TextEditingController();
  MembershipPlan? _plan;
  bool _picked = false;

  @override
  void dispose() {
    _ref.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final m = ref.watch(myMemberProvider).value, gym = ref.watch(gymProvider).value;
    if (m == null || gym == null) return Scaffold(appBar: AppBar(), body: const PageList(children: [Empty(icon: Icons.payments_outlined, title: 'No membership yet', body: 'Ask the front desk to set one up.')]));
    final plans = ref.watch(plansProvider).value ?? const <MembershipPlan>[];
    final payments = ref.watch(memberPaymentsProvider(m.id)).value ?? const <Payment>[];
    final balance = m.due > 0;
    if (!_picked && plans.isNotEmpty) {
      _picked = true;
      _plan = balance && m.standing() == Standing.active ? null : plans.where((p) => p.id == m.planId).firstOrNull ?? plans.first;
    }
    final plan = _plan, amount = plan?.price ?? m.due;
    final waiting = payments.any((p) => !p.confirmed);
    final link = upiLink(upiId: gym.upiId, payee: gym.name, amount: amount, note: '${m.name} ${plan?.name ?? 'balance'}');
    return Scaffold(
      appBar: AppBar(),
      body: PageList(maxWidth: 560, children: [
        Text('Fees and payments', style: context.t.headlineLarge),
        const SizedBox(height: Gap.l),
        if (waiting) Panel(color: context.c.yellowTint, child: Text('The gym is checking a payment you reported. Your dates change once they confirm it.', style: context.t.titleSmall)),
        if (plans.isNotEmpty || balance)
          Section('Choose what to pay', top: Gap.s, children: [
            RadioGroup<String>(
              groupValue: plan?.id ?? '',
              onChanged: (v) => setState(() => _plan = plans.where((p) => p.id == v).firstOrNull),
              child: RowGroup(children: [
                if (balance) RadioListTile(value: '', title: const Text('Balance due'), secondary: Text(money(m.due), style: context.t.titleMedium)),
                for (final p in plans) RadioListTile(value: p.id, title: Text(p.name), subtitle: Text('${p.months} ${p.months == 1 ? 'month' : 'months'}'), secondary: Text(money(p.price), style: context.t.titleMedium)),
              ]),
            ),
          ]),
        if (amount > 0) ...[
          const SizedBox(height: Gap.xl),
          if (gym.upiId.isEmpty)
            Text('Pay ${money(amount)} at the front desk. ${gym.name} has not added a UPI ID yet.', style: context.t.bodyLarge)
          else ...[
            FilledButton(onPressed: () => openLink(context, link, orElse: 'No UPI app opened. Scan the code from another phone, or copy the UPI ID.'), child: Text('Pay ${money(amount)} with a UPI app')),
            const SizedBox(height: Gap.l),
            Row(children: [
              CodeBox(link, size: 112, label: 'UPI code for ${money(amount)}'),
              const SizedBox(width: Gap.l),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('Or scan from another phone', style: context.t.bodySmall),
                  SelectableText(gym.upiId, style: context.t.titleMedium),
                  TextButton(
                    onPressed: () async {
                      await Clipboard.setData(ClipboardData(text: gym.upiId));
                      if (context.mounted) say(context, 'UPI ID copied');
                    },
                    child: const Text('Copy UPI ID'),
                  ),
                ]),
              ),
            ]),
            Section('After you pay', children: [
              Form(
                key: _form,
                child: Column(children: [
                  Field('UPI reference number', _ref, required: true, keyboard: TextInputType.number, hint: '12 digits', helper: 'Your UPI app shows it on the receipt.', validate: (s) => s.replaceAll(RegExp(r'\s'), '').length >= 6 ? null : 'Enter the full reference'),
                  BusyButton('Tell the gym you paid', () async {
                    if (!_form.currentState!.validate()) return;
                    if (await attempt(context, () => ref.read(gymActionsProvider).reportPayment(m, amount, plan: plan, ref: _ref.text), done: 'Sent to the gym')) _ref.clear();
                  }),
                ]),
              ),
            ]),
          ],
        ],
        Section('Past payments', children: [
          if (payments.isEmpty) Text('None recorded yet.', style: context.t.bodySmall),
          if (payments.isNotEmpty)
            RowGroup(children: [
              for (final p in payments)
                Row2(title: money(p.amount), sub: '${p.note}, ${p.method}, ${parseDay(p.date) == null ? '' : niceDate(parseDay(p.date)!)}',
                    trailing: p.confirmed ? Tag('Paid', ink: context.c.green, fill: context.c.greenTint, icon: Icons.check_rounded) : Tag('Checking', ink: context.c.yellowInk, fill: context.c.yellowTint)),
            ]),
        ]),
      ]),
    );
  }
}
