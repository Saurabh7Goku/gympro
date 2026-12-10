import '../../../core/widgets/premium_layout.dart';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:collection/collection.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../auth/presentation/auth_providers.dart';
import '../../plans/presentation/plan_providers.dart';
import '../data/routine_repository.dart';
import 'workout_providers.dart';

part 'routine_screen.g.dart';

@Riverpod(keepAlive: true)
RoutineRepository routineRepository(Ref ref) =>
    FirestoreRoutineRepository(FirebaseFirestore.instance);

@riverpod
Stream<List<RoutineRecord>> savedRoutines(Ref ref) {
  final user = ref.watch(authStateProvider).value;
  if (user == null) return Stream.value(const []);
  return ref.watch(routineRepositoryProvider).watch(user.uid);
}

class RoutineScreen extends ConsumerStatefulWidget {
  const RoutineScreen({super.key});
  @override
  ConsumerState<RoutineScreen> createState() => _RoutineScreenState();
}

class _RoutineScreenState extends ConsumerState<RoutineScreen> {
  final _name = TextEditingController();
  List<Map<String, dynamic>> _catalogue = [];
  List<String> _selected = [];
  String? _editingId;
  int? _editingRevision;
  bool _loadingCatalogue = true;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadCatalogue();
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _loadCatalogue() async {
    final uid = ref.read(authStateProvider).value?.uid;
    if (uid == null) return;
    try {
      final items = await ref
          .read(exerciseCatalogueRepositoryProvider)
          .browse(uid: uid);
      if (mounted)
        setState(() {
          _catalogue = items;
          _loadingCatalogue = false;
        });
    } catch (error) {
      if (mounted)
        setState(() {
          _error = 'Exercise list could not be loaded: $error';
          _loadingCatalogue = false;
        });
    }
  }

  void _edit(RoutineRecord routine) => setState(() {
    _editingId = routine.id;
    _editingRevision = routine.revision;
    _name.text = routine.name;
    _selected = [...routine.exerciseIds];
    _error = null;
  });
  void _newRoutine() => setState(() {
    _editingId = null;
    _editingRevision = null;
    _name.clear();
    _selected = [];
    _error = null;
  });

  Future<void> _save() async {
    final uid = ref.read(authStateProvider).value?.uid;
    if (uid == null || _selected.isEmpty || _name.text.trim().isEmpty) {
      setState(() => _error = 'Add a name and at least one exercise.');
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final result = await ref
          .read(routineRepositoryProvider)
          .save(
            uid,
            id: _editingId,
            expectedRevision: _editingRevision,
            name: _name.text,
            exerciseIds: _selected,
          );
      ref.invalidate(savedRoutinesProvider);
      if (mounted) {
        setState(() {
          _editingId = result.id;
          _editingRevision = result.revision;
        });
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('Routine saved.')));
      }
    } catch (error) {
      if (mounted)
        setState(() => _error = 'Routine could not be saved: $error');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _addExercise() async {
    final options = _catalogue
        .where((exercise) => !_selected.contains(exercise['id']))
        .toList();
    final picked = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (context) => SimpleDialog(
        title: const Text('Choose an exercise'),
        children: options.isEmpty
            ? const [
                Padding(
                  padding: EdgeInsets.all(20),
                  child: Text(
                    'No more exercises are available. Add a custom exercise or import the reviewed catalogue.',
                  ),
                ),
              ]
            : [
                for (final item in options.take(60))
                  SimpleDialogOption(
                    onPressed: () => Navigator.pop(context, item),
                    child: Text(item['name'] as String? ?? 'Exercise'),
                  ),
              ],
      ),
    );
    if (picked != null) setState(() => _selected.add(picked['id'] as String));
  }

  @override
  Widget build(BuildContext context) {
    final uid = ref.watch(authStateProvider).value?.uid;
    return AppPage(
      appBar: AppBar(
        title: const Text('Workout routines'),
        actions: [
          IconButton(
            tooltip: 'New routine',
            onPressed: _newRoutine,
            icon: const Icon(Icons.add),
          ),
        ],
      ),
      body: ListView(
        padding: AppLayout.pagePadding(context),
        children: [
          Text(
            'Save a sequence you can reuse',
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          const SizedBox(height: 8),
          const Text(
            'Routines store approved catalogue or account-owned exercise IDs. Reordering a routine changes future sessions only.',
          ),
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextField(
                    controller: _name,
                    decoration: const InputDecoration(
                      labelText: 'Routine name',
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(child: Text('Exercises · ${_selected.length}')),
                      TextButton.icon(
                        onPressed: _loadingCatalogue ? null : _addExercise,
                        icon: const Icon(Icons.add),
                        label: const Text('Add'),
                      ),
                    ],
                  ),
                  if (_loadingCatalogue) const LinearProgressIndicator(),
                  if (_selected.isNotEmpty)
                    SizedBox(
                      height: (_selected.length * 62).clamp(0, 300).toDouble(),
                      child: ReorderableListView.builder(
                        itemCount: _selected.length,
                        onReorder: (oldIndex, newIndex) => setState(() {
                          if (newIndex > oldIndex) newIndex--;
                          final item = _selected.removeAt(oldIndex);
                          _selected.insert(newIndex, item);
                        }),
                        itemBuilder: (context, index) {
                          final id = _selected[index];
                          final exercise = _catalogue
                              .where((item) => item['id'] == id)
                              .firstOrNull;
                          return ListTile(
                            key: ValueKey(id),
                            leading: const Icon(Icons.drag_handle),
                            title: Text(
                              exercise?['name'] as String? ??
                                  'Unavailable exercise',
                            ),
                            trailing: IconButton(
                              tooltip: 'Remove',
                              onPressed: () =>
                                  setState(() => _selected.removeAt(index)),
                              icon: const Icon(Icons.close),
                            ),
                          );
                        },
                      ),
                    ),
                  if (_error != null)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: Text(
                        _error!,
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.error,
                        ),
                      ),
                    ),
                  FilledButton(
                    onPressed: _saving ? null : _save,
                    child: Text(
                      _saving
                          ? 'Saving…'
                          : _editingId == null
                          ? 'Save routine'
                          : 'Update routine',
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),
          Text('Your routines', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 8),
          ref
              .watch(savedRoutinesProvider)
              .when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (error, _) =>
                    Text('Routines could not be loaded: $error'),
                data: (items) {
                  if (items.isEmpty)
                    return const Card(
                      child: Padding(
                        padding: EdgeInsets.all(18),
                        child: Text('No routines saved yet.'),
                      ),
                    );
                  return Column(
                    children: [
                      for (final item in items)
                        Card(
                          child: ListTile(
                            title: Text(item.name),
                            subtitle: Text(
                              '${item.exerciseIds.length} exercises${item.pending ? ' · Sync pending' : ''}',
                            ),
                            onTap: () => _edit(item),
                            trailing: PopupMenuButton<String>(
                              onSelected: (value) async {
                                if (value == 'edit') _edit(item);
                                if (value == 'delete' && uid != null) {
                                  await ref
                                      .read(routineRepositoryProvider)
                                      .delete(uid, item.id);
                                  ref.invalidate(savedRoutinesProvider);
                                }
                                if (value == 'start' && uid != null) {
                                  final snapshots = item.exerciseIds
                                      .map(
                                        (id) => _catalogue
                                            .where(
                                              (exercise) =>
                                                  exercise['id'] == id,
                                            )
                                            .firstOrNull,
                                      )
                                      .whereType<Map<String, dynamic>>()
                                      .map(
                                        (exercise) => <String, dynamic>{
                                          'exerciseId': exercise['id'],
                                          'exerciseName': exercise['name'],
                                          'instructionSnapshot':
                                              exercise['instructions'],
                                          'equipmentSnapshot':
                                              exercise['equipment'],
                                        },
                                      )
                                      .toList(growable: false);
                                  await ref
                                      .read(workoutRepositoryProvider)
                                      .start(
                                        uid,
                                        routineId: item.id,
                                        exerciseIds: item.exerciseIds,
                                        plannedExercises: snapshots,
                                      );
                                  ref.invalidate(activeWorkoutProvider);
                                  if (context.mounted) context.go('/train');
                                }
                              },
                              itemBuilder: (_) => const [
                                PopupMenuItem(
                                  value: 'start',
                                  child: Text('Start routine'),
                                ),
                                PopupMenuItem(
                                  value: 'edit',
                                  child: Text('Edit / reorder'),
                                ),
                                PopupMenuItem(
                                  value: 'delete',
                                  child: Text('Delete'),
                                ),
                              ],
                            ),
                          ),
                        ),
                    ],
                  );
                },
              ),
        ],
      ),
    );
  }
}
