import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/dates.dart';
import '../../data/providers.dart';
import '../../logic/membership.dart';
import '../../models/models.dart';
import '../../theme/app_theme.dart';
import '../../ui/kit.dart';
import 'member_screens.dart';

class MembersTab extends ConsumerStatefulWidget {
  const MembersTab({super.key});
  @override
  ConsumerState<MembersTab> createState() => _MembersTabState();
}

class _MembersTabState extends ConsumerState<MembersTab> {
  String _q = '', _filter = 'all';

  static bool _match(Member m, String f) => switch (f) {
        'all' => true,
        'owes' => m.due > 0,
        _ => m.standing().name == f,
      };

  @override
  Widget build(BuildContext context) => Scaffold(
        floatingActionButton: FloatingActionButton.extended(onPressed: () => showMemberForm(context), icon: const Icon(Icons.person_add_alt_1_rounded), label: const Text('Add member')),
        body: Live(ref.watch(membersProvider), (all) {
          final found = [for (final m in searchMembers(all, _q)) if (_match(m, _filter)) m];
          String count(String f, String label) => '$label ${all.where((m) => _match(m, f)).length}';
          Widget rows(List<Member> list) => RowGroup(children: [
                for (final m in list)
                  Row2(
                    leading: Monogram(m.name),
                    title: m.name,
                    sub: [
                      if (m.planName.isNotEmpty) m.planName,
                      if (m.due > 0) '${money(m.due)} due' else if (parseDay(m.endsOn) case final end? when !m.frozen) '${end.isBefore(dateOnly(DateTime.now())) ? 'ended' : 'to'} ${niceDay(end)}',
                    ].join(', '),
                    trailing: Tag.standing(context, m.standing()),
                    onTap: () => push(context, MemberScreen(m.id)),
                  ),
              ]);
          final half = (found.length + 1) ~/ 2;
          return PageList(maxWidth: roomy(context) ? 1240 : 760, children: [
            const TabHeader('Members'),
            TextField(onChanged: (v) => setState(() => _q = v), decoration: const InputDecoration(hintText: 'Search name or phone', prefixIcon: Icon(Icons.search_rounded))),
            const SizedBox(height: Gap.s),
            Choice<String>(scroll: true, value: _filter, onChanged: (v) => setState(() => _filter = v), options: {
              'all': count('all', 'All'), Standing.active.name: count('active', 'Active'), Standing.dueSoon.name: count('dueSoon', 'Due soon'),
              Standing.expired.name: count('expired', 'Expired'), 'owes': count('owes', 'Owes money'), Standing.frozen.name: count('frozen', 'On hold'), Standing.none.name: count('none', 'No plan'),
            }),
            const SizedBox(height: Gap.m),
            if (all.isEmpty)
              Empty(icon: Icons.groups_outlined, title: 'Add your first member', body: 'Or share your gym code from More, and approve people as they join.', action: 'Add member', onAction: () => showMemberForm(context))
            else if (found.isEmpty)
              const Empty(icon: Icons.search_off_rounded, title: 'No members match', body: 'Try another name or filter.')
            else
              roomy(context) && found.length > 6
                  ? Row(crossAxisAlignment: CrossAxisAlignment.start, children: [Expanded(child: rows(found.sublist(0, half))), const SizedBox(width: Gap.l), Expanded(child: rows(found.sublist(half)))])
                  : rows(found),
            const SizedBox(height: 70),
          ]);
        }),
      );
}
