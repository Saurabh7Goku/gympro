import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';

import '../../core/dates.dart';
import '../../core/doc_store.dart';
import '../../data/actions.dart';
import '../../data/providers.dart';
import '../../data/session.dart';
import '../../models/models.dart';
import '../../theme/app_theme.dart';
import '../../ui/kit.dart';
import '../../ui/look.dart';
import '../shared/about_screen.dart';
import '../shared/gym_parts.dart';
import '../shared/scan_screen.dart';
import 'coaching_tab.dart';
import 'member_screens.dart';
import '../../web/parts.dart';

class MoreTab extends ConsumerWidget {
  const MoreTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(sessionProvider);
    final gym = ref.watch(gymProvider).value;
    final leads = (ref.watch(leadsProvider).value ?? const <Doc>[]).where((l) => l.data.str('status') == 'open').length;
    return PageList(side: const [AppSettings()], children: [
      TabHeader('More', sub: '${s.name}, ${s.role.label.toLowerCase()}'),
      if (gym != null)
        Panel(
          padding: const EdgeInsets.all(Gap.page),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Gym code for members', style: context.t.labelMedium),
            SelectableText(gym.code, style: context.t.displayMedium?.copyWith(letterSpacing: 4)),
            const SizedBox(height: Gap.xs),
            Text('Members enter this after they create an account. You approve each one.', style: context.t.bodySmall),
            const SizedBox(height: Gap.l),
            Wrap(spacing: Gap.s, runSpacing: Gap.s, children: [
              FilledButton(onPressed: () => SharePlus.instance.share(ShareParams(text: 'Join ${gym.name} on the GymPro app. Create an account and enter the gym code ${gym.code}.')), child: const Text('Invite members')),
              OutlinedButton(
                onPressed: () async {
                  await Clipboard.setData(ClipboardData(text: gym.code));
                  if (context.mounted) say(context, 'Gym code copied');
                },
                child: const Text('Copy code'),
              ),
            ]),
          ]),
        ),
      Section('Run the gym', children: [
        RowGroup(children: [
          if (BandScope.maybeOf(context) == null)
            Row2(leading: const IconTile(Icons.assignment_rounded), title: 'Coaching', sub: 'Programs, diet plans, challenges and exercises', onTap: () => push(context, const Scaffold(body: CoachingTab(back: true)))),
          Row2(leading: const IconTile(Icons.qr_code_2_rounded, tone: 1), title: 'Check-in code', sub: 'Show or print it at the front desk', onTap: () => push(context, const PosterScreen())),
          Row2(leading: const IconTile(Icons.campaign_rounded, tone: 2), title: 'Notices', sub: 'Holidays, offers and news', onTap: () => push(context, const NoticeAdmin())),
          Row2(leading: const IconTile(Icons.event_rounded, tone: 3), title: 'Classes', sub: 'Weekly timetable and bookings', onTap: () => push(context, const ClassAdmin())),
          Row2(leading: const IconTile(Icons.contact_phone_rounded, tone: 4), title: 'Enquiries', sub: leads == 0 ? 'People who asked about joining' : '$leads open', onTap: () => push(context, const LeadsScreen())),
          if (s.isOwner) Row2(leading: const IconTile(Icons.sports_rounded, tone: 0), title: 'Trainers', sub: '${ref.watch(staffProvider).value?.length ?? 0} with access', onTap: () => push(context, const TrainersScreen())),
          if (s.isOwner) Row2(leading: const IconTile(Icons.settings_rounded, tone: 1), title: 'Gym details', sub: 'Address, hours and UPI ID', onTap: () => push(context, const GymDetails())),
        ]),
      ]),
    ]);
  }
}

class PosterScreen extends ConsumerWidget implements FullPage {
  const PosterScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final gym = ref.watch(gymProvider).value;
    final white = context.c.onHero;
    if (gym == null) return const Scaffold(body: Center(child: CircularProgressIndicator()));
    return Scaffold(
      backgroundColor: context.c.hero,
      appBar: AppBar(backgroundColor: context.c.hero, foregroundColor: white),
      body: PageList(maxWidth: 460, children: [
        Text('Check in at ${gym.name}', textAlign: TextAlign.center, style: context.t.displaySmall?.copyWith(color: white)),
        const SizedBox(height: Gap.xl),
        Center(child: CodeBox(GymCode.poster(gym.id), size: 260, label: 'Check-in code for ${gym.name}')),
        const SizedBox(height: Gap.xl),
        Text('Open GymPro, tap the scan button at the bottom, and point it here.', textAlign: TextAlign.center, style: context.t.titleMedium?.copyWith(color: white)),
        const SizedBox(height: Gap.xxl),
        Text('Take a screenshot to print it. Self check-ins are marked "scanned in" on your desk, so you can spot any that look wrong.', textAlign: TextAlign.center, style: context.t.bodyMedium?.copyWith(color: white)),
      ]),
    );
  }
}

class NoticeAdmin extends ConsumerWidget {
  const NoticeAdmin({super.key});

  Future<void> _edit(BuildContext context, WidgetRef ref, [Doc? n]) async {
    final title = TextEditingController(text: n?.data.str('title')), body = TextEditingController(text: n?.data.str('body'));
    final form = GlobalKey<FormState>();
    final gym = ref.read(gymActionsProvider);
    await showSheet<void>(context, title: n == null ? 'Post a notice' : 'Edit notice', about: 'Every member sees this on Home. It does not send a phone notification.', child: Form(
      key: form,
      child: Builder(builder: (context) => Column(children: [
            Field('Title', title, required: true),
            Field('Message', body, required: true, lines: 6),
            BusyButton(n == null ? 'Post notice' : 'Save notice', () async {
              if (form.currentState!.validate() &&
                  await attempt(context, () => gym.save('notices', n?.id, {'title': title.text.trim(), 'body': body.text.trim(), 'at': n?.data.str('at') ?? DateTime.now().toUtc().toIso8601String()}), done: n == null ? 'Notice posted' : 'Notice saved') &&
                  context.mounted) Navigator.pop(context);
            }),
            if (n != null)
              TextButton(onPressed: () async {
                if (await attempt(context, () => gym.delete('notices', n.id), done: 'Notice deleted') && context.mounted) Navigator.pop(context);
              }, child: const Text('Delete notice')),
          ])),
    ));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) => _AdminList(
        title: 'Notices', add: 'Post notice', onAdd: () => _edit(context, ref),
        child: Live(ref.watch(noticesProvider), (list) => list.isEmpty
            ? const Empty(icon: Icons.campaign_outlined, title: 'No notices yet', body: 'Tell members about holidays, new equipment or offers.')
            : RowGroup(children: [for (final n in list) Row2(title: n.data.str('title'), sub: '${n.data.time('at') == null ? '' : '${relativeDay(n.data.time('at')!)}. '}${n.data.str('body')}', onTap: () => _edit(context, ref, n))])),
      );
}

class ClassAdmin extends ConsumerWidget {
  const ClassAdmin({super.key});

  Future<void> _edit(BuildContext context, WidgetRef ref, [Doc? c]) async {
    final d = c?.data ?? const <String, dynamic>{};
    final name = TextEditingController(text: d['name'] as String?), coach = TextEditingController(text: d['coach'] as String?);
    final spots = TextEditingController(text: '${d['spots'] ?? 12}'), minutes = TextEditingController(text: '${d['minutes'] ?? 60}');
    final form = GlobalKey<FormState>();
    final gym = ref.read(gymActionsProvider);
    var weekday = (d['weekday'] as num?)?.toInt() ?? 1;
    final hm = ((d['time'] as String?) ?? '07:00').split(':');
    var time = TimeOfDay(hour: int.parse(hm.first), minute: int.parse(hm.last));
    await showSheet<void>(context, title: c == null ? 'Add class' : 'Edit class', child: StatefulBuilder(builder: (context, rebuild) => Form(
          key: form,
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Field('Class name', name, required: true, hint: 'Yoga, HIIT, Zumba'),
            Field('Coach', coach, required: true, caps: TextCapitalization.words),
            Choice<int>(label: 'Every', options: {for (var i = 0; i < 7; i++) i + 1: weekdayNames[i].substring(0, 3)}, value: weekday, onChanged: (v) => rebuild(() => weekday = v)),
            OutlinedButton.icon(
              icon: const Icon(Icons.schedule_rounded), label: Text('Starts at ${time.format(context)}'),
              onPressed: () async {
                final t = await showTimePicker(context: context, initialTime: time);
                if (t != null) rebuild(() => time = t);
              },
            ),
            const SizedBox(height: Gap.l),
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Expanded(child: Field('Spots', spots, number: true, required: true)),
              const SizedBox(width: Gap.m),
              Expanded(child: Field('Minutes', minutes, number: true, required: true)),
            ]),
            BusyButton('Save class', () async {
              if (form.currentState!.validate() &&
                  await attempt(context, () => gym.save('classes', c?.id, {
                    'name': name.text.trim(), 'coach': coach.text.trim(), 'weekday': weekday, 'spots': int.parse(spots.text), 'minutes': int.parse(minutes.text),
                    'time': '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}',
                  }), done: 'Class saved') &&
                  context.mounted) Navigator.pop(context);
            }),
            if (c != null)
              TextButton(onPressed: () async {
                if (await attempt(context, () => gym.delete('classes', c.id), done: 'Class deleted') && context.mounted) Navigator.pop(context);
              }, child: const Text('Delete class')),
          ]),
        )));
  }

  void _who(BuildContext context, Doc c, DateTime at) => showSheet<void>(context, title: c.data.str('name'), about: '${niceWeekday(at)} ${niceDay(at)}, ${niceTime(at)}', child: Consumer(builder: (context, ref, _) {
        final booked = [for (final b in ref.watch(bookingsProvider).value ?? const <Doc>[]) if (b.data.str('classId') == c.id && b.data.str('date') == dayKey(at)) b];
        return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          if (booked.isEmpty) Text('Nobody has booked yet.', style: context.t.bodySmall),
          if (booked.isNotEmpty) RowGroup(children: [for (final b in booked) Row2(title: ref.watch(memberProvider(b.data.str('memberId')))?.name ?? 'Former member')]),
          const SizedBox(height: Gap.l),
          OutlinedButton(onPressed: () {
            Navigator.pop(context);
            _edit(context, ref, c);
          }, child: const Text('Edit class')),
        ]);
      }));

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bookings = ref.watch(bookingsProvider).value ?? const <Doc>[];
    return _AdminList(
      title: 'Classes', add: 'Add class', onAdd: () => _edit(context, ref),
      child: Live(ref.watch(classesProvider), (list) => list.isEmpty
          ? const Empty(icon: Icons.event_outlined, title: 'No classes yet', body: 'Add your weekly timetable and members can book a spot.')
          : RowGroup(children: [
              for (final c in upcoming(list, DateTime.now()))
                Row2(title: c.doc.data.str('name'), sub: '${niceWeekday(c.at)} ${niceTime(c.at)}, ${c.doc.data.str('coach')}',
                    trailing: Text('${bookings.where((b) => b.data.str('classId') == c.doc.id && b.data.str('date') == dayKey(c.at)).length} of ${c.doc.data.whole('spots')}', style: context.t.titleMedium),
                    onTap: () => _who(context, c.doc, c.at)),
            ])),
    );
  }
}

class LeadsScreen extends ConsumerWidget {
  const LeadsScreen({super.key});

  Future<void> _edit(BuildContext context, WidgetRef ref, [Doc? l]) async {
    final name = TextEditingController(text: l?.data.str('name')), phone = TextEditingController(text: l?.data.str('phone')), note = TextEditingController(text: l?.data.str('note'));
    final form = GlobalKey<FormState>();
    final gym = ref.read(gymActionsProvider), today = ref.read(todayProvider);
    var source = l?.data.str('source') ?? 'Walk-in';
    var follow = parseDay(l?.data.str('followUp')) ?? addDays(today, 1);
    await showSheet<void>(context, title: l == null ? 'Add enquiry' : l.data.str('name'), child: StatefulBuilder(builder: (context, rebuild) {
      Future<void> save(Json extra, String done) async {
        if (form.currentState!.validate() &&
            await attempt(context, () => gym.save('leads', l?.id, {'name': name.text.trim(), 'phone': phone.text.trim(), 'note': note.text.trim(), 'source': source, 'followUp': dayKey(follow), 'status': 'open', ...extra}), done: done) &&
            context.mounted) Navigator.pop(context);
      }

      return Form(
        key: form,
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          if (l != null)
            Padding(
              padding: const EdgeInsets.only(bottom: Gap.l),
              child: Wrap(spacing: Gap.s, runSpacing: Gap.s, children: [
                OutlinedButton.icon(onPressed: () => call(context, l.data.str('phone')), icon: const Icon(Icons.call_outlined), label: const Text('Call')),
                OutlinedButton.icon(onPressed: () => whatsapp(context, l.data.str('phone'), 'Hi ${l.data.str('name').split(' ').first}, thanks for asking about ${ref.read(gymProvider).value?.name ?? 'our gym'}. '), icon: const Icon(Icons.chat_outlined), label: const Text('WhatsApp')),
              ]),
            ),
          Field('Name', name, required: true, caps: TextCapitalization.words),
          Field('Phone number', phone, required: true, keyboard: TextInputType.phone),
          Choice<String>(label: 'Heard about you from', options: const {'Walk-in': 'Walk-in', 'Friend': 'Friend', 'Instagram': 'Instagram', 'Google': 'Google', 'Other': 'Other'}, value: source, onChanged: (v) => rebuild(() => source = v)),
          Field('Note', note, lines: 3),
          OutlinedButton.icon(
            icon: const Icon(Icons.event_outlined), label: Text('Call back ${dayPhrase(follow, today)}'),
            onPressed: () async {
              final first = follow.isBefore(today) ? follow : today;
              final d = await showDatePicker(context: context, initialDate: follow, firstDate: first, lastDate: addDays(today, 365));
              if (d != null) rebuild(() => follow = d);
            },
          ),
          const SizedBox(height: Gap.l),
          BusyButton('Save enquiry', () => save(const {}, 'Enquiry saved')),
          if (l != null) ...[
            const SizedBox(height: Gap.s),
            OutlinedButton(
              onPressed: () async {
                final nav = Navigator.of(context);
                String? id;
                final ok = await attempt(context, () async {
                  id = await gym.addMember(name: name.text, phone: phone.text, notes: note.text);
                  await gym.save('leads', l.id, {'status': 'joined'});
                }, done: 'Added as a member');
                if (ok) {
                  nav.pop();
                  nav.push(MaterialPageRoute<void>(builder: (_) => MemberScreen(id!)));
                }
              },
              child: const Text('They joined. Make them a member'),
            ),
            TextButton(onPressed: () => save({'status': 'lost'}, 'Enquiry closed'), child: const Text('Not interested. Close it')),
          ],
        ]),
      );
    }));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final today = ref.watch(todayProvider);
    return _AdminList(
      title: 'Enquiries', add: 'Add enquiry', onAdd: () => _edit(context, ref),
      child: Live(ref.watch(leadsProvider), (all) {
        final open = [for (final l in all) if (l.data.str('status') == 'open') l]..sort((a, b) => a.data.str('followUp').compareTo(b.data.str('followUp')));
        final joined = all.where((l) => l.data.str('status') == 'joined').length, closed = all.length - open.length;
        return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          if (closed > 0) Padding(padding: const EdgeInsets.only(bottom: Gap.l), child: Text('$joined of $closed past enquiries joined.', style: context.t.bodyMedium)),
          if (open.isEmpty) const Empty(icon: Icons.contact_phone_outlined, title: 'No open enquiries', body: 'Note down people who ask about joining, and the app reminds you to call them back.'),
          if (open.isNotEmpty)
            RowGroup(children: [
              for (final l in open)
                Row2(title: l.data.str('name'), sub: '${l.data.str('source')}. ${l.data.str('note')}', onTap: () => _edit(context, ref, l),
                    trailing: switch (parseDay(l.data.str('followUp'))) {
                      final d? when !d.isAfter(today) => Tag(daysBetween(d, today) == 0 ? 'Call today' : 'Overdue', ink: context.c.yellowInk, fill: context.c.yellowTint),
                      final d? => Text(relativeDay(d, today), style: context.t.bodySmall),
                      _ => null,
                    }),
            ]),
        ]);
      }),
    );
  }
}

class TrainersScreen extends ConsumerWidget {
  const TrainersScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final members = ref.watch(membersProvider).value ?? const <Member>[];
    return Scaffold(
      appBar: AppBar(title: const Text('Trainers')),
      body: PageList(children: [
        Text('To add a trainer, share your gym code with them. When their request arrives on your desk, choose "Approve as trainer". Trainers never see money.', style: context.t.bodyMedium),
        const SizedBox(height: Gap.l),
        Live(ref.watch(staffProvider), (list) => list.isEmpty
            ? const Empty(icon: Icons.sports_outlined, title: 'No trainers yet', body: 'You can run the gym on your own too.')
            : RowGroup(children: [
                for (final t in list)
                  Row2(leading: Monogram(t.data.str('name', '?')), title: t.data.str('name'), sub: switch (members.where((m) => m.trainerUid == t.id).length) { 1 => '1 member', final n => '$n members' },
                      trailing: TextButton(
                        onPressed: () async {
                          if (await confirm(context, title: 'Remove ${t.data.str('name')}?', body: 'They lose access to your gym straight away.', action: 'Remove trainer') && context.mounted) await attempt(context, () => ref.read(gymActionsProvider).delete('access', t.id), done: 'Trainer removed');
                        },
                        child: const Text('Remove'),
                      )),
              ])),
      ]),
    );
  }
}

class GymDetails extends ConsumerStatefulWidget {
  const GymDetails({super.key});
  @override
  ConsumerState<GymDetails> createState() => _GymDetailsState();
}

class _GymDetailsState extends ConsumerState<GymDetails> {
  final _form = GlobalKey<FormState>();
  late final Gym? _gym = ref.read(gymProvider).value;
  late final _name = TextEditingController(text: _gym?.name), _phone = TextEditingController(text: _gym?.phone), _address = TextEditingController(text: _gym?.address);
  late final _hours = TextEditingController(text: _gym?.hours), _upi = TextEditingController(text: _gym?.upiId);

  @override
  void dispose() {
    for (final t in [_name, _phone, _address, _hours, _upi]) {
      t.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(),
        body: Form(
          key: _form,
          child: PageList(maxWidth: 560, children: [
            Text('Gym details', style: context.t.headlineLarge),
            const SizedBox(height: Gap.l),
            Field('Gym name', _name, required: true, caps: TextCapitalization.words),
            Field('Phone number', _phone, keyboard: TextInputType.phone),
            Field('Address', _address, lines: 3),
            Field('Opening hours', _hours, lines: 3, hint: 'Monday to Saturday 6 am to 10 pm'),
            Field('UPI ID for fees', _upi, keyboard: TextInputType.emailAddress, caps: TextCapitalization.none, hint: 'yourgym@bank', helper: 'Members pay this ID directly from their own UPI app. Check it carefully.',
                validate: (s) => RegExp(r'^[\w.\-]{2,}@[A-Za-z][\w.\-]+$').hasMatch(s) ? null : 'A UPI ID looks like name@bank'),
            BusyButton('Save details', () async {
              if (!_form.currentState!.validate()) return;
              final ok = await attempt(context, () => ref.read(gymActionsProvider).updateGym({
                    'name': _name.text.trim(), 'phone': _phone.text.trim(), 'address': _address.text.trim(), 'hours': _hours.text.trim(), 'upiId': _upi.text.trim(),
                  }), done: 'Gym details saved');
              if (ok && context.mounted) Navigator.pop(context);
            }),
          ]),
        ),
      );
}

class _AdminList extends StatelessWidget {
  const _AdminList({required this.title, required this.add, required this.onAdd, required this.child});
  final String title, add;
  final VoidCallback onAdd;
  final Widget child;
  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(title)),
        floatingActionButton: FloatingActionButton.extended(onPressed: onAdd, icon: const Icon(Icons.add_rounded), label: Text(add)),
        body: PageList(children: [child]),
      );
}
