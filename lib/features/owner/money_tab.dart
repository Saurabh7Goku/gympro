import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:share_plus/share_plus.dart';

import '../../core/dates.dart';
import '../../core/doc_store.dart';
import '../../data/actions.dart';
import '../../data/providers.dart';
import '../../models/models.dart';
import '../../theme/app_theme.dart';
import '../../ui/charts.dart';
import '../../ui/kit.dart';
import '../../ui/look.dart';
import 'member_screens.dart';

String _short(double v) => v >= 100000 ? '${kg(double.parse((v / 100000).toStringAsFixed(1)))}L' : v >= 1000 ? '${kg(double.parse((v / 1000).toStringAsFixed(1)))}k' : '${v.round()}';

/// Marks a payment a member reported as received and renews them.
Future<bool> confirmReported(BuildContext context, WidgetRef ref, Payment p) async {
  final m = ref.read(memberProvider(p.memberId)), planId = p.data.strOrNull('planId');
  final plan = (ref.read(plansProvider).value ?? const <MembershipPlan>[]).where((x) => x.id == planId).firstOrNull;
  final problem = m == null ? 'This member was removed.' : planId != null && plan == null ? 'That plan was deleted. Reject this and renew them by hand.' : null;
  if (problem != null) {
    say(context, problem);
    return false;
  }
  return attempt(context, () => ref.read(gymActionsProvider).confirmPayment(p, m!, plan), done: 'Payment confirmed');
}

class MoneyTab extends ConsumerStatefulWidget {
  const MoneyTab({super.key});
  @override
  ConsumerState<MoneyTab> createState() => _MoneyTabState();
}

class _MoneyTabState extends ConsumerState<MoneyTab> {
  int _back = 0;

  @override
  Widget build(BuildContext context) {
    final today = ref.watch(todayProvider);
    DateTime month(int back) => addMonths(DateTime(today.year, today.month), -back);
    bool inside(String day, int back) => day.startsWith(dayKey(month(back)).substring(0, 7));
    final payments = ref.watch(paymentsProvider).value ?? const <Payment>[];
    final expenses = ref.watch(expensesProvider).value ?? const <Doc>[];
    final members = ref.watch(membersProvider).value ?? const <Member>[];
    num income(int b) => payments.where((p) => p.confirmed && inside(p.date, b)).fold(0, (a, p) => a + p.amount);
    num spent(int b) => expenses.where((e) => inside(e.data.str('date'), b)).fold(0, (a, e) => a + e.data.real('amount'));
    final waiting = [for (final p in payments) if (!p.confirmed) p];
    final here = [for (final p in payments) if (p.confirmed && inside(p.date, _back)) p];
    final owed = members.fold<num>(0, (a, m) => a + m.due);
    final byMethod = {for (final m in paymentMethods) m: here.where((p) => p.method == m).fold<num>(0, (a, p) => a + p.amount)}..removeWhere((_, v) => v == 0);
    final white = context.c.onHero;
    final paid = [
      Section('Payments', children: [
        if (here.isEmpty) Text('None this month.', style: context.t.bodySmall),
        if (here.isNotEmpty)
          RowGroup(children: [
            for (final p in here.take(60)) Row2(title: p.memberName, sub: '${niceDay(parseDay(p.date)!)}, ${p.note}, ${p.method}', trailing: Text(money(p.amount), style: context.t.titleMedium), onTap: () => push(context, MemberScreen(p.memberId))),
          ]),
        if (here.length > 60) Padding(padding: const EdgeInsets.only(top: Gap.s), child: Text('Showing 60 of ${here.length}. Export to see them all.', style: context.t.bodySmall)),
      ]),
    ];
    return PageList(
      side: [
      if (byMethod.length > 1) Section('How members paid', children: [Panel(child: BarList(points: [for (final m in byMethod.entries) Point(m.key, m.value.toDouble())], format: (v) => '₹${_short(v)}'))]),
      if (owed > 0)
        Section('Still owed, ${money(owed)}', children: [
          RowGroup(children: [for (final m in members.where((m) => m.due > 0)) Row2(title: m.name, trailing: Text(money(m.due), style: context.t.titleMedium), onTap: () => push(context, MemberScreen(m.id)))]),
        ]),
      Section('Expenses', action: 'Add expense', onAction: () => _expense(), children: [
        if (!expenses.any((e) => inside(e.data.str('date'), _back))) Text('None recorded this month.', style: context.t.bodySmall)
        else
          RowGroup(children: [
            for (final e in expenses)
              if (inside(e.data.str('date'), _back))
                Row2(title: e.data.str('name'), sub: niceDay(parseDay(e.data.str('date'))!), trailing: Text(money(e.data.real('amount')), style: context.t.titleMedium), onTap: () => _expense(e)),
          ]),
      ]),
      Section('Membership plans', action: 'Add plan', onAction: () => _plan(), children: [
        RowGroup(children: [
          for (final p in ref.watch(plansProvider).value ?? const <MembershipPlan>[])
            Row2(title: p.name, sub: '${p.months} ${p.months == 1 ? 'month' : 'months'}, ${members.where((m) => m.planId == p.id).length} members', trailing: Text(money(p.price), style: context.t.titleMedium), onTap: () => _plan(p)),
        ]),
      ]),
        if (!roomy(context)) ...paid,
      ],
      children: [
      TabHeader('Money', actions: [IconButton(tooltip: 'Export payments', onPressed: () => _export(payments, expenses), icon: const Icon(Icons.ios_share_rounded))]),
      HeroBlock(
        photo: 'push',
        padding: const EdgeInsets.fromLTRB(22, Gap.s, 12, 22),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(children: [
            Expanded(child: Text(DateFormat('MMMM yyyy').format(month(_back)), style: context.t.titleMedium?.copyWith(color: white))),
            IconButton(tooltip: 'Month before', color: white, disabledColor: white.withValues(alpha: .4), onPressed: _back >= 5 ? null : () => setState(() => _back++), icon: const Icon(Icons.chevron_left_rounded)),
            IconButton(tooltip: 'Month after', color: white, disabledColor: white.withValues(alpha: .4), onPressed: _back == 0 ? null : () => setState(() => _back--), icon: const Icon(Icons.chevron_right_rounded)),
          ]),
          Figure(money(income(_back)), 'collected', size: 64, color: white),
          const SizedBox(height: Gap.l),
          FigureRow([Figure(money(spent(_back)), 'Spent', size: 28, color: white), Figure(money(income(_back) - spent(_back)), 'Left over', size: 28, color: white)]),
        ]),
      ),
      if (waiting.isNotEmpty)
        Section('Payments to confirm', children: [
          Text('Check each reference in your bank or UPI app first. Confirming updates the member\'s dates.', style: context.t.bodySmall),
          const SizedBox(height: Gap.s),
          RowGroup(children: [
            for (final p in waiting) Row2(title: '${p.memberName}, ${money(p.amount)}', sub: '${p.note}. Reference ${p.ref}', onTap: () => _confirm(p)),
          ]),
        ]),
      Section('Collected each month', children: [
        Panel(child: ColumnChart(name: 'Collected each month', points: [for (var b = 5; b >= 0; b--) Point(DateFormat('MMM').format(month(b)), income(b).toDouble())], format: money, axis: _short)),
      ]),
        if (roomy(context)) ...paid,
    ]);
  }

  Future<void> _confirm(Payment p) => showSheet<void>(
        context,
        title: 'Confirm ${money(p.amount)}?',
        about: '${p.memberName}, ${p.note}. UPI reference ${p.ref}.',
        child: Builder(builder: (context) {
          final gym = ref.read(gymActionsProvider);
          return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            BusyButton('I received this', () async {
              if (await confirmReported(context, ref, p) && context.mounted) Navigator.pop(context);
            }),
            TextButton(
              onPressed: () async {
                if (await attempt(context, () => gym.delete('payments', p.id), done: 'Report rejected') && context.mounted) Navigator.pop(context);
              },
              child: const Text('I did not receive it'),
            ),
          ]);
        }),
      );

  Future<void> _expense([Doc? e]) async {
    final name = TextEditingController(text: e?.data.str('name')), amount = TextEditingController(text: e == null ? '' : '${e.data.whole('amount')}');
    final form = GlobalKey<FormState>();
    final gym = ref.read(gymActionsProvider), today = ref.read(todayProvider);
    var day = parseDay(e?.data.str('date')) ?? today;
    await showSheet<void>(context, title: e == null ? 'Add expense' : 'Edit expense', child: StatefulBuilder(builder: (context, rebuild) => Form(
          key: form,
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Field('What for', name, required: true, hint: 'Rent, electricity, repairs'),
            Field('Amount', amount, number: true, required: true),
            OutlinedButton.icon(
              onPressed: () async {
                final d = await showDatePicker(context: context, initialDate: day, firstDate: DateTime(2015), lastDate: today.isAfter(day) ? today : day);
                if (d != null) rebuild(() => day = d);
              },
              icon: const Icon(Icons.event_outlined), label: Text(niceDate(day)),
            ),
            const SizedBox(height: Gap.l),
            BusyButton('Save expense', () async {
              if (form.currentState!.validate() && await attempt(context, () => gym.save('expenses', e?.id, {'name': name.text.trim(), 'amount': num.parse(amount.text), 'date': dayKey(day)}), done: 'Expense saved') && context.mounted) Navigator.pop(context);
            }),
            if (e != null)
              TextButton(onPressed: () async {
                if (await attempt(context, () => gym.delete('expenses', e.id), done: 'Expense deleted') && context.mounted) Navigator.pop(context);
              }, child: const Text('Delete expense')),
          ]),
        )));
  }

  Future<void> _plan([MembershipPlan? p]) async {
    final name = TextEditingController(text: p?.name), months = TextEditingController(text: '${p?.months ?? 1}'), price = TextEditingController(text: p == null ? '' : '${p.price}');
    final form = GlobalKey<FormState>();
    final gym = ref.read(gymActionsProvider);
    await showSheet<void>(context, title: p == null ? 'Add plan' : 'Edit plan', about: p == null ? null : 'Changes apply to new renewals. Current members keep their dates.', child: Form(
      key: form,
      child: Builder(builder: (context) => Column(children: [
            Field('Plan name', name, required: true, hint: 'Monthly, Student, Couple'),
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Expanded(child: Field('Months', months, number: true, required: true, validate: (s) => int.parse(s) < 1 || int.parse(s) > 60 ? 'From 1 to 60' : null)),
              const SizedBox(width: Gap.m),
              Expanded(child: Field('Price', price, number: true, required: true)),
            ]),
            BusyButton('Save plan', () async {
              if (form.currentState!.validate() && await attempt(context, () => gym.save('plans', p?.id, {'name': name.text.trim(), 'months': int.parse(months.text), 'price': num.parse(price.text)}), done: 'Plan saved') && context.mounted) Navigator.pop(context);
            }),
            if (p != null)
              TextButton(onPressed: () async {
                if (await attempt(context, () => gym.delete('plans', p.id), done: 'Plan deleted') && context.mounted) Navigator.pop(context);
              }, child: const Text('Delete plan')),
          ])),
    ));
  }

  Future<void> _export(List<Payment> payments, List<Doc> expenses) async {
    final rows = <List<Object?>>[
      ['Date', 'Type', 'Name', 'Amount', 'Method', 'Reference', 'Note'],
      for (final p in payments) if (p.confirmed) [p.date, 'Payment', p.memberName, p.amount, p.method, p.ref, p.note],
      for (final e in expenses) [e.data.str('date'), 'Expense', e.data.str('name'), -e.data.real('amount'), '', '', ''],
    ];
    // The mark at the start makes Excel read names in any script correctly.
    final bytes = utf8.encode('﻿${GymActions.csv(rows)}');
    final name = 'gympro-money-${dayKey(DateTime.now())}.csv';
    await attempt(context, () => SharePlus.instance.share(ShareParams(files: [XFile.fromData(bytes, mimeType: 'text/csv', name: name)], fileNameOverrides: [name], subject: 'GymPro payments, last 6 months')));
  }
}
