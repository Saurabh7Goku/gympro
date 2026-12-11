import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/dates.dart';
import '../../core/doc_store.dart';
import '../../data/providers.dart';
import '../../logic/membership.dart';
import '../../theme/app_theme.dart';
import '../../ui/kit.dart';

/// Pieces used by both the member side and the gym side.

Future<void> openLink(BuildContext context, String link, {required String orElse}) async {
  var ok = false;
  try {
    ok = await launchUrl(Uri.parse(link), mode: LaunchMode.externalApplication);
  } catch (_) {}
  if (!ok && context.mounted) say(context, orElse);
}

Future<void> call(BuildContext context, String phone) =>
    openLink(context, 'tel:${phone.replaceAll(RegExp(r'[^0-9+]'), '')}', orElse: 'This device cannot make calls. The number is $phone.');

/// Opens WhatsApp with the message filled in. The person still presses send.
Future<void> whatsapp(BuildContext context, String phone, String message) async {
  final n = whatsappNumber(phone);
  if (n == null) return say(context, 'Add a full phone number first.');
  await openLink(context, 'https://wa.me/$n?text=${Uri.encodeComponent(message)}', orElse: 'WhatsApp did not open. Is it installed?');
}

/// Always dark on white so phones can read it in either theme.
class CodeBox extends StatelessWidget {
  const CodeBox(this.data, {required this.label, this.size = 200, super.key});
  final String data, label;
  final double size;
  @override
  Widget build(BuildContext context) => Semantics(
        label: label,
        image: true,
        child: Container(
          padding: const EdgeInsets.all(Gap.m),
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
          child: QrImageView(data: data, size: size, padding: EdgeInsets.zero, eyeStyle: const QrEyeStyle(eyeShape: QrEyeShape.square, color: Color(0xFF172033)), dataModuleStyle: const QrDataModuleStyle(dataModuleShape: QrDataModuleShape.square, color: Color(0xFF172033))),
        ),
      );
}

/// The next date a weekly class runs. Today counts until it has started.
DateTime nextClass(Json c, DateTime now) {
  final t = c.str('time', '00:00').split(':');
  var d = addDays(dateOnly(now), (c.whole('weekday', 1) - now.weekday) % 7);
  d = DateTime(d.year, d.month, d.day, int.tryParse(t.first) ?? 0, int.tryParse(t.last) ?? 0);
  return d.isAfter(now) ? d : DateTime(d.year, d.month, d.day + 7, d.hour, d.minute);
}

List<({Doc doc, DateTime at})> upcoming(List<Doc> classes, DateTime now) =>
    [for (final c in classes) (doc: c, at: nextClass(c.data, now))]..sort((a, b) => a.at.compareTo(b.at));

const challengeMetrics = {'visits': 'Gym visits', 'workouts': 'Workouts logged', 'minutes': 'Minutes trained', 'volume': 'Kilograms moved'};

class Leaderboard extends ConsumerWidget {
  const Leaderboard(this.challenge, {this.me, super.key});
  final Doc challenge;
  final String? me;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final d = challenge.data, target = d.whole('target');
    final today = ref.watch(todayProvider);
    final start = parseDay(d.str('startsOn')), end = parseDay(d.str('endsOn'));
    return Live(ref.watch(scoresProvider(challenge.id)), (scores) {
      final ranked = [...scores]..sort((a, b) => b.data.whole('value').compareTo(a.data.whole('value')));
      final mine = ranked.where((s) => s.data.str('memberId') == me).firstOrNull;
      final v = mine?.data.whole('value') ?? 0;
      return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text(
          start != null && start.isAfter(today) ? 'Starts ${dayPhrase(start, today)}' : end == null ? '' : end.isBefore(today) ? 'Finished ${niceDay(end)}' : 'Ends ${dayPhrase(end, today)}',
          style: context.t.bodySmall,
        ),
        if (me != null) ...[
          const SizedBox(height: Gap.m),
          Text('You: $v of $target ${challengeMetrics[d.str('metric')]?.toLowerCase() ?? ''}', style: context.t.titleMedium),
          const SizedBox(height: Gap.s),
          Meter(value: v, of: target, color: context.c.protein, height: 14, label: '$v of $target'),
        ],
        const SizedBox(height: Gap.l),
        if (ranked.isEmpty) Text('Nobody is on the board yet.', style: context.t.bodySmall),
        if (ranked.isNotEmpty)
          RowGroup(children: [
            for (var i = 0; i < ranked.length && i < 20; i++)
              Row2(
                // Equal scores share a place.
                leading: SizedBox(width: 28, child: Text('${ranked.indexWhere((s) => s.data.whole('value') == ranked[i].data.whole('value')) + 1}', style: context.t.headlineSmall)),
                title: ranked[i].data.str('memberId') == me ? '${ranked[i].data.str('name')} (you)' : ranked[i].data.str('name'),
                trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                  if (ranked[i].data.whole('value') >= target && target > 0) Padding(padding: const EdgeInsets.only(right: Gap.s), child: Icon(Icons.check_circle_rounded, color: context.c.green, semanticLabel: 'Target reached')),
                  Text('${ranked[i].data.whole('value')}', style: context.t.titleMedium),
                ]),
              ),
          ]),
      ]);
    });
  }
}
