import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/providers.dart';
import '../../data/session.dart';
import '../../theme/app_theme.dart';
import '../../ui/kit.dart';
import '../../web/shell.dart' show leaveSample;

/// Appearance, credits and sign out. Shown to members, trainers and owners.
class AppSettings extends ConsumerWidget {
  const AppSettings({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(sessionProvider);
    final session = ref.read(sessionProvider.notifier);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Section('Appearance', children: [
        SegmentedButton<ThemeMode>(
          showSelectedIcon: false,
          segments: const [ButtonSegment(value: ThemeMode.system, label: Text('Auto')), ButtonSegment(value: ThemeMode.light, label: Text('Light')), ButtonSegment(value: ThemeMode.dark, label: Text('Dark'))],
          selected: {ref.watch(themeModeProvider)},
          onSelectionChanged: (v) => ref.read(themeModeProvider.notifier).set(v.first),
        ),
      ]),
      Section('App', children: [
        RowGroup(children: [
          Row2(title: 'Credits and licences', onTap: () => push(context, const CreditsScreen())),
          if (s.demo)
            Row2(title: 'Reset the sample gym', sub: 'Puts every sample record back', onTap: () async {
              if (await confirm(context, title: 'Reset the sample gym?', body: 'Everything you changed while looking around is undone.', action: 'Reset')) await session.resetDemo();
            }),
          Row2(title: s.demo ? 'Leave the sample gym' : 'Sign out', danger: true, onTap: () async {
            if (s.demo && onWeb) return leaveSample(ref);
            if (s.demo || await confirm(context, title: 'Sign out?', body: 'Your records stay safe in your account.', action: 'Sign out', danger: false)) await session.signOut();
          }),
          if (!s.demo)
            Row2(title: 'Delete account', danger: true, onTap: () => showSheet<void>(
                  context,
                  title: 'Delete your account?',
                  about: s.isOwner
                      ? 'This erases your gym, its members, payments and programs, and everything you recorded. Members lose access. It cannot be undone, so export your payments first.'
                      : 'This erases your workouts, food, measurements and account. Your gym keeps its own membership and payment records. It cannot be undone.',
                  child: const _DeleteAccount(),
                )),
        ]),
      ]),
    ]);
  }
}

class _DeleteAccount extends ConsumerStatefulWidget {
  const _DeleteAccount();
  @override
  ConsumerState<_DeleteAccount> createState() => _DeleteAccountState();
}

class _DeleteAccountState extends ConsumerState<_DeleteAccount> {
  final _form = GlobalKey<FormState>(), _password = TextEditingController();

  @override
  void dispose() {
    _password.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Form(
        key: _form,
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Field('Your password', _password, required: true, obscure: true, action: TextInputAction.done),
          BusyButton('Delete everything', () async {
            if (!_form.currentState!.validate()) return;
            final nav = Navigator.of(context);
            if (await attempt(context, () => ref.read(sessionProvider.notifier).deleteAccount(_password.text)) && nav.mounted) nav.popUntil((r) => r.isFirst);
          }),
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Keep my account')),
        ]),
      );
}

class CreditsScreen extends StatelessWidget {
  const CreditsScreen({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Credits')),
        body: PageList(children: [
          _part(context, 'Exercise videos', 'From the wger project, wger.de, by Goulart. Licensed under Creative Commons Attribution-ShareAlike 4.0 (creativecommons.org/licenses/by-sa/4.0). '
              'Changed for this app: shortened to 16 seconds or less, resized and sound removed. The changed clips are available under the same licence.'),
          _part(context, 'Animated figure', 'Drawn for GymPro. It follows each movement and lights up the muscles that do most of the work.'),
          _part(context, 'Exercise photos and steps', 'From free-exercise-db by yuhonas on GitHub, released to the public domain under the Unlicense. Photos were resized and tinted, and some steps were reworded.'),
          _part(context, 'Typefaces', 'Unbounded, Manrope, Teko and Hind, each under the SIL Open Font License 1.1.'),
          _part(context, 'Food values', 'Rounded estimates for typical servings. They are not medical or dietary advice.'),
          const SizedBox(height: Gap.xl),
          OutlinedButton(onPressed: () => showLicensePage(context: context, applicationName: 'GymPro'), child: const Text('Open source licences')),
        ]),
      );

  Widget _part(BuildContext context, String title, String body) => Section(title, top: Gap.l, children: [Text(body)]);
}
