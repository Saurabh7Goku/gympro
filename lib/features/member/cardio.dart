import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/actions.dart';
import '../../theme/app_theme.dart';
import '../../ui/kit.dart';

const _kinds = ['Running', 'Walking', 'Cycling', 'Rowing', 'Skipping', 'Swimming', 'Class', 'Sport'];
const _distance = {'Running', 'Walking', 'Cycling', 'Rowing', 'Swimming'};

Future<void> showCardioSheet(BuildContext context, WidgetRef ref) => showSheet(context, title: 'Log cardio', child: const _CardioForm());

class _CardioForm extends ConsumerStatefulWidget {
  const _CardioForm();
  @override
  ConsumerState<_CardioForm> createState() => _CardioFormState();
}

class _CardioFormState extends ConsumerState<_CardioForm> {
  final _form = GlobalKey<FormState>();
  final _minutes = TextEditingController(text: '30'), _km = TextEditingController();
  String _kind = _kinds.first;

  @override
  void dispose() {
    _minutes.dispose();
    _km.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    final minutes = int.parse(_minutes.text);
    final ok = await attempt(
      context,
      () => ref.read(myActionsProvider).save('workouts', null, {
        'name': _kind, 'kind': 'cardio', 'minutes': minutes, 'km': _distance.contains(_kind) ? double.tryParse(_km.text) ?? 0 : 0,
        'startedAt': DateTime.now().subtract(Duration(minutes: minutes)).toUtc().toIso8601String(), 'items': const <Object>[], 'records': const <String>[],
      }),
      done: '$_kind saved',
    );
    if (ok && mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) => Form(
        key: _form,
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Choice<String>(label: 'Activity', options: {for (final k in _kinds) k: k}, value: _kind, onChanged: (v) => setState(() => _kind = v)),
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Expanded(child: Field('Minutes', _minutes, number: true, required: true, validate: (s) => int.parse(s) < 1 || int.parse(s) > 600 ? 'Between 1 and 600' : null)),
            if (_distance.contains(_kind)) ...[const SizedBox(width: Gap.m), Expanded(child: Field('Distance', _km, number: true, decimal: true, suffix: 'km', hint: 'Optional'))],
          ]),
          BusyButton('Save activity', _save),
        ]),
      );
}
