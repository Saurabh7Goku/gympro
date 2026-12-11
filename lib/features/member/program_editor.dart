import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/dates.dart';
import '../../data/actions.dart';
import '../../data/exercise_library.dart';
import '../../data/providers.dart';
import '../../models/models.dart';
import '../../theme/app_theme.dart';
import '../../ui/kit.dart';
import '../../ui/motion.dart';
import 'exercise_screens.dart';
import 'today_tab.dart';
import 'workout_screen.dart';

/// Writes a program, either for the whole gym or just for this member.
class ProgramEditor extends ConsumerStatefulWidget {
  const ProgramEditor({required this.forGym, this.program, super.key});
  final bool forGym;
  final Program? program;
  @override
  ConsumerState<ProgramEditor> createState() => _ProgramEditorState();
}

class _ProgramEditorState extends ConsumerState<ProgramEditor> {
  final _form = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.program?.name);
  late final _about = TextEditingController(text: widget.program?.about);
  late String _level = widget.program?.level ?? 'Beginner';
  late final List<ProgramDay> _days = [...?widget.program?.days];
  bool _changed = false;

  @override
  void initState() {
    super.initState();
    if (_days.isEmpty) _days.add(const ProgramDay(name: 'Day 1', items: []));
  }

  @override
  void dispose() {
    _name.dispose();
    _about.dispose();
    super.dispose();
  }

  void _edit(VoidCallback f) => setState(() {
        f();
        _changed = true;
      });

  void _items(int d, List<ProgramItem> items) => _edit(() => _days[d] = ProgramDay(name: _days[d].name, items: items));

  Future<void> _rename(int d) async {
    final text = TextEditingController(text: _days[d].name);
    final form = GlobalKey<FormState>();
    await showSheet<void>(context, title: 'Name this day', child: Form(
      key: form,
      child: Builder(builder: (context) => Column(children: [
            Field('Day name', text, required: true, hint: 'Push, Legs or Monday', validate: (s) => [for (var i = 0; i < _days.length; i++) if (i != d) _days[i].name].contains(s) ? 'Another day has this name' : null),
            BusyButton('Save name', () async {
              if (!form.currentState!.validate()) return;
              _edit(() => _days[d] = ProgramDay(name: text.text.trim(), items: _days[d].items));
              Navigator.pop(context);
            }),
          ])),
    ));
  }

  Future<void> _add(int d) async {
    final e = await push<Exercise>(context, const ExerciseBrowser(pick: true));
    if (e != null) _items(d, [..._days[d].items, ProgramItem(exerciseId: e.id, reps: e.timed ? '30' : '10', rest: e.timed ? 45 : 90)]);
  }

  Future<void> _change(int d, int i, Exercise? e) async {
    var item = _days[d].items[i];
    final reps = TextEditingController(text: item.reps);
    final timed = e?.timed ?? false;
    await showSheet<void>(context, title: e?.name ?? 'Exercise', child: StatefulBuilder(builder: (context, rebuild) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          NumberStepper(label: 'Sets', value: item.sets.toDouble(), step: 1, min: 1, max: 12, onChanged: (v) => rebuild(() => item = ProgramItem(exerciseId: item.exerciseId, sets: v.round(), reps: item.reps, rest: item.rest))),
          Field(timed ? 'Seconds' : 'Reps', reps, hint: timed ? '30' : '8-12', keyboard: TextInputType.text, caps: TextCapitalization.none),
          NumberStepper(label: 'Rest', unit: 'seconds', value: item.rest.toDouble(), step: 15, max: 600, onChanged: (v) => rebuild(() => item = ProgramItem(exerciseId: item.exerciseId, sets: item.sets, reps: item.reps, rest: v.round()))),
          FilledButton(onPressed: () => Navigator.pop(context), child: const Text('Done')),
        ])));
    if (!mounted) return;
    final text = RegExp(r'\d').hasMatch(reps.text) ? reps.text.trim() : item.reps;
    _items(d, [..._days[d].items]..[i] = ProgramItem(exerciseId: item.exerciseId, sets: item.sets, reps: text, rest: item.rest));
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    final days = [for (final d in _days) if (d.items.isNotEmpty) d];
    if (days.isEmpty) return say(context, 'Add at least one exercise first.');
    final p = Program(id: widget.program?.id ?? newId(), name: _name.text.trim(), about: _about.text.trim(), level: _level, days: days);
    final ok = await attempt(
      context,
      () => widget.forGym ? ref.read(gymActionsProvider).save('programs', p.id, p.toJson()) : ref.read(myActionsProvider).save('programs', p.id, p.toJson()),
      done: 'Program saved',
    );
    if (ok && mounted) {
      setState(() => _changed = false);
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final library = ref.watch(libraryProvider).value;
    return PopScope(
      canPop: !_changed,
      onPopInvokedWithResult: (popped, _) async {
        if (popped || !await confirm(context, title: 'Leave without saving?', body: 'Your changes to this program will be lost.', action: 'Leave') || !context.mounted) return;
        setState(() => _changed = false);
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (context.mounted) Navigator.pop(context);
        });
      },
      child: Scaffold(
        appBar: AppBar(),
        bottomNavigationBar: BottomAction(BusyButton('Save program', _save)),
        body: Form(
          key: _form,
          onChanged: () => _changed = true,
          child: PageList(children: [
            Text(widget.program == null ? 'New program' : 'Edit program', style: context.t.headlineLarge),
            const SizedBox(height: Gap.l),
            Field('Name', _name, required: true, hint: 'Upper and lower split'),
            Field('What it is for', _about, lines: 3, hint: 'Optional'),
            Choice<String>(label: 'Level', value: _level, onChanged: (v) => _edit(() => _level = v), options: const {'Beginner': 'Beginner', 'Intermediate': 'Intermediate', 'Advanced': 'Advanced'}),
            for (var d = 0; d < _days.length; d++)
              Padding(
                padding: const EdgeInsets.only(bottom: Gap.l),
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  Row(children: [
                    Expanded(child: Text(_days[d].name, style: context.t.titleLarge)),
                    IconButton(tooltip: 'Rename ${_days[d].name}', onPressed: () => _rename(d), icon: const Icon(Icons.edit_outlined)),
                    if (_days.length > 1) IconButton(tooltip: 'Remove ${_days[d].name}', onPressed: () => _edit(() => _days.removeAt(d)), icon: const Icon(Icons.delete_outline_rounded)),
                  ]),
                  if (_days[d].items.isNotEmpty)
                    Material(
                      color: context.c.surface,
                      borderRadius: BorderRadius.circular(16),
                      clipBehavior: Clip.antiAlias,
                      child: ReorderableListView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        buildDefaultDragHandles: false,
                        itemCount: _days[d].items.length,
                        onReorderItem: (from, to) {
                          final items = [..._days[d].items];
                          items.insert(to, items.removeAt(from));
                          _items(d, items);
                        },
                        itemBuilder: (context, i) {
                          final item = _days[d].items[i], e = library?.byId[item.exerciseId];
                          return InkWell(
                            key: ValueKey('$d-$i-${item.exerciseId}'),
                            onTap: () => _change(d, i, e),
                            child: Padding(
                              padding: const EdgeInsets.fromLTRB(Gap.m, Gap.s, 0, Gap.s),
                              child: Row(children: [
                                ExerciseThumb(e, size: 44),
                                const SizedBox(width: Gap.m),
                                Expanded(
                                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                    Text(exerciseName(library, item.exerciseId), style: context.t.titleSmall),
                                    Text('${item.sets} x ${item.reps}${e?.timed ?? false ? ' seconds' : ''}, rest ${clock(item.rest)}', style: context.t.bodySmall),
                                  ]),
                                ),
                                IconButton(tooltip: 'Remove', onPressed: () => _items(d, [..._days[d].items]..removeAt(i)), icon: const Icon(Icons.close_rounded)),
                                ReorderableDragStartListener(index: i, child: const SizedBox.square(dimension: 48, child: Icon(Icons.drag_indicator_rounded, semanticLabel: 'Drag to reorder'))),
                              ]),
                            ),
                          );
                        },
                      ),
                    ),
                  Align(alignment: Alignment.centerLeft, child: TextButton.icon(onPressed: () => _add(d), icon: const Icon(Icons.add_rounded), label: const Text('Add exercise'))),
                ]),
              ),
            if (_days.length < 7)
              OutlinedButton(
                onPressed: () => _edit(() {
                  var n = _days.length + 1;
                  while (_days.any((d) => d.name == 'Day $n')) {
                    n++;
                  }
                  _days.add(ProgramDay(name: 'Day $n', items: const []));
                }),
                child: const Text('Add another day'),
              ),
          ]),
        ),
      ),
    );
  }
}
