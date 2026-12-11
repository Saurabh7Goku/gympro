import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/doc_store.dart';
import '../../data/actions.dart';
import '../../data/providers.dart';
import '../../data/session.dart';
import '../../logic/fitness.dart';
import '../../theme/app_theme.dart';
import '../../ui/kit.dart';
import '../shared/about_screen.dart';

class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});
  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  final _form = GlobalKey<FormState>();
  late final Json _p = ref.read(profileProvider);
  late final _year = TextEditingController(text: _num('birthYear'));
  late final _height = TextEditingController(text: _num('heightCm'));
  late final _weight = TextEditingController(text: _num('weightKg'));
  late final _goalKg = TextEditingController(text: _num('goalKg'));
  late String _sex = _p.str('sex', 'male');
  late Goal _goal = Goal.of(_p.strOrNull('goal'));
  late Activity _activity = Activity.of(_p.strOrNull('activity'));

  String _num(String k) => _p.real(k) > 0 ? _p.real(k).toString().replaceFirst(RegExp(r'\.0$'), '') : '';

  @override
  void dispose() {
    for (final t in [_year, _height, _weight, _goalKg]) {
      t.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    await attempt(
      context,
      () => ref.read(myActionsProvider).saveProfile({
        'sex': _sex, 'birthYear': int.parse(_year.text), 'heightCm': double.parse(_height.text), 'weightKg': double.parse(_weight.text),
        'goalKg': double.tryParse(_goalKg.text) ?? 0, 'goal': _goal.name, 'activity': _activity.name,
      }),
      done: 'Saved. Your food targets are updated.',
    );
  }

  static String? Function(String) _between(num a, num b) => (s) => double.parse(s) < a || double.parse(s) > b ? 'Enter a value from $a to $b' : null;

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(sessionProvider);
    final share = ref.watch(meProvider).value?.flag('share') ?? false;
    final now = DateTime.now().year;
    return Scaffold(
      appBar: AppBar(),
      body: Form(
        key: _form,
        child: PageList(maxWidth: 560, children: [
          Text(s.name, style: context.t.headlineLarge),
          Text(s.email, style: context.t.bodySmall),
          Section('About you', children: [
            Text('Used on this account to work out your calorie, protein and water targets.', style: context.t.bodySmall),
            const SizedBox(height: Gap.l),
            Choice<String>(label: 'Sex, for the calorie formula', value: _sex, onChanged: (v) => setState(() => _sex = v), options: const {'male': 'Male', 'female': 'Female'}),
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Expanded(child: Field('Birth year', _year, number: true, required: true, validate: _between(now - 100, now - 12))),
              const SizedBox(width: Gap.m),
              Expanded(child: Field('Height', _height, number: true, decimal: true, required: true, suffix: 'cm', validate: _between(100, 250))),
            ]),
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Expanded(child: Field('Weight', _weight, number: true, decimal: true, required: true, suffix: 'kg', validate: _between(25, 350))),
              const SizedBox(width: Gap.m),
              Expanded(child: Field('Goal weight', _goalKg, number: true, decimal: true, suffix: 'kg', hint: 'Optional', validate: _between(25, 350))),
            ]),
            Choice<Goal>(label: 'Goal', value: _goal, onChanged: (v) => setState(() => _goal = v), options: {for (final g in Goal.values) g: g.label}),
            Choice<Activity>(label: 'Your day outside the gym', value: _activity, onChanged: (v) => setState(() => _activity = v), options: {for (final a in Activity.values) a: a.label}),
            BusyButton('Save', _save),
          ]),
          Section('Privacy', children: [
            Panel(
              padding: const EdgeInsets.symmetric(vertical: Gap.xs),
              child: SwitchListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: Gap.l),
                title: const Text('Share training with your gym'),
                subtitle: const Text('Your owner and trainers see your workouts and weight, so they can coach you. Food and photos are never shared.'),
                value: share,
                onChanged: (v) => attempt(context, () => ref.read(myActionsProvider).updateMe({'share': v})),
              ),
            ),
          ]),
          const AppSettings(),
        ]),
      ),
    );
  }
}
