import '../../../core/widgets/premium_layout.dart';

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../auth/presentation/auth_providers.dart';
import '../../exercises/presentation/exercise_technique_section.dart';
import '../../plans/presentation/plan_providers.dart';
import '../../profile/presentation/profile_providers.dart';
import '../../workouts/presentation/workout_providers.dart';

class TrainScreen extends ConsumerStatefulWidget {
  const TrainScreen({super.key});

  @override
  ConsumerState<TrainScreen> createState() => _TrainScreenState();
}

class _TrainScreenState extends ConsumerState<TrainScreen> {
  final _exercise = TextEditingController();
  final _reps = TextEditingController(text: '8');
  final _load = TextEditingController(text: '0');
  final _rpe = TextEditingController();
  final _notes = TextEditingController();
  Timer? _ticker;
  DateTime _clock = DateTime.now();
  int _restSeconds = 90;
  String _setType = 'working';
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() => _clock = DateTime.now());
    });
  }

  @override
  void dispose() {
    _ticker?.cancel();
    _exercise.dispose();
    _reps.dispose();
    _load.dispose();
    _rpe.dispose();
    _notes.dispose();
    super.dispose();
  }

  Future<void> _mutate(
    Future<void> Function() action, {
    String? success,
  }) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await action();
      ref.invalidate(activeWorkoutProvider);
      if (success != null && mounted)
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(success)));
    } catch (error) {
      if (mounted) setState(() => _error = error.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _showExerciseTechnique(Map<String, dynamic> plannedExercise) {
    final uid = ref.read(authStateProvider).value?.uid;
    final exerciseId =
        plannedExercise['exerciseId'] as String? ??
        plannedExercise['id'] as String?;
    final name =
        plannedExercise['exerciseName'] as String? ?? exerciseId ?? 'Exercise';
    final fallback = <String, dynamic>{
      ...plannedExercise,
      'name': name,
      'instructions': plannedExercise['instructions'] as List? ?? const [],
    };
    final Future<Map<String, dynamic>?> exerciseFuture =
        uid != null && exerciseId != null
        ? ref
              .read(exerciseCatalogueRepositoryProvider)
              .exerciseById(uid: uid, exerciseId: exerciseId)
        : Future.value(fallback);

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (context) => SafeArea(
        child: DraggableScrollableSheet(
          expand: false,
          builder: (context, controller) =>
              FutureBuilder<Map<String, dynamic>?>(
                future: exerciseFuture,
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  final exercise = snapshot.data ?? fallback;
                  final instructions =
                      exercise['instructions'] as List? ?? const [];
                  final mistakes =
                      exercise['commonMistakes'] as List? ?? const [];
                  final cautions = exercise['cautions'] as List? ?? const [];
                  return ListView(
                    controller: controller,
                    padding: const EdgeInsets.all(22),
                    children: [
                      Text(
                        name,
                        style: Theme.of(context).textTheme.headlineSmall,
                      ),
                      if (snapshot.hasError) ...[
                        const SizedBox(height: 8),
                        const Text(
                          'Exercise details could not be loaded. Follow your coach’s instructions and use a comfortable range of motion.',
                        ),
                      ],
                      const SizedBox(height: 14),
                      ExerciseTechniqueSection(exercise: exercise),
                      if (instructions.isNotEmpty) ...[
                        const SizedBox(height: 16),
                        Text(
                          'Technique steps',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        for (final (index, instruction) in instructions.indexed)
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 5),
                            child: Text('${index + 1}. $instruction'),
                          ),
                      ],
                      if (mistakes.isNotEmpty) ...[
                        const SizedBox(height: 12),
                        Text(
                          'Avoid',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        for (final mistake in mistakes)
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 3),
                            child: Text('• $mistake'),
                          ),
                      ],
                      if (cautions.isNotEmpty) ...[
                        const SizedBox(height: 12),
                        Text(
                          'Cautions',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        for (final caution in cautions)
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 3),
                            child: Text('• $caution'),
                          ),
                      ],
                    ],
                  );
                },
              ),
        ),
      ),
    );
  }

  DateTime? _date(Map<String, dynamic> payload, String key) =>
      DateTime.tryParse(payload[key] as String? ?? '');

  String _elapsedLabel(int seconds) =>
      '${(seconds ~/ 3600).toString().padLeft(2, '0')}:${((seconds ~/ 60) % 60).toString().padLeft(2, '0')}:${(seconds % 60).toString().padLeft(2, '0')}';

  Future<void> _adjustRest(
    String uid,
    String sessionId,
    DateTime deadline,
    int seconds,
  ) async {
    final next = deadline.add(Duration(seconds: seconds));
    await _mutate(() async {
      await ref
          .read(workoutRepositoryProvider)
          .setRestTimerDeadline(
            uid,
            sessionId,
            next.isBefore(_clock) ? _clock : next,
          );
      await HapticFeedback.selectionClick();
    });
  }

  Future<void> _editSet(
    String uid,
    String sessionId,
    Map<String, dynamic> set,
    bool imperial,
  ) async {
    final exercise = TextEditingController(
      text: set['exerciseName'] as String? ?? '',
    );
    final reps = TextEditingController(text: set['reps']?.toString() ?? '');
    final loadKg = (set['loadKg'] as num?)?.toDouble() ?? 0;
    final load = TextEditingController(
      text: (imperial ? loadKg / 0.45359237 : loadKg).toStringAsFixed(1),
    );
    final rpe = TextEditingController(text: set['rpe']?.toString() ?? '');
    final notes = TextEditingController(text: set['notes'] as String? ?? '');
    var type = set['setType'] as String? ?? 'working';
    String? validationError;
    try {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => StatefulBuilder(
          builder: (context, dialogSetState) => AlertDialog(
            title: const Text('Edit completed set'),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: exercise,
                    maxLength: 100,
                    decoration: const InputDecoration(labelText: 'Exercise'),
                  ),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: reps,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(labelText: 'Reps'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextField(
                          controller: load,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          decoration: InputDecoration(
                            labelText: 'Load (${imperial ? 'lb' : 'kg'})',
                          ),
                        ),
                      ),
                    ],
                  ),
                  DropdownButtonFormField<String>(
                    value: type,
                    decoration: const InputDecoration(labelText: 'Set type'),
                    items: const [
                      DropdownMenuItem(value: 'warmup', child: Text('Warm-up')),
                      DropdownMenuItem(
                        value: 'working',
                        child: Text('Working'),
                      ),
                      DropdownMenuItem(value: 'drop', child: Text('Drop')),
                      DropdownMenuItem(
                        value: 'failure',
                        child: Text('Failure'),
                      ),
                    ],
                    onChanged: (value) =>
                        dialogSetState(() => type = value ?? type),
                  ),
                  TextField(
                    controller: rpe,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: const InputDecoration(
                      labelText: 'RPE (optional)',
                    ),
                  ),
                  TextField(
                    controller: notes,
                    maxLength: 500,
                    maxLines: 3,
                    decoration: const InputDecoration(
                      labelText: 'Set note (optional)',
                    ),
                  ),
                  if (validationError != null)
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        validationError!,
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.error,
                        ),
                      ),
                    ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Cancel'),
              ),
              FilledButton(
                onPressed: () {
                  final repCount = int.tryParse(reps.text);
                  final enteredLoad = double.tryParse(load.text);
                  final enteredRpe = rpe.text.trim().isEmpty
                      ? null
                      : double.tryParse(rpe.text);
                  if (exercise.text.trim().isEmpty ||
                      exercise.text.length > 100 ||
                      repCount == null ||
                      repCount < 1 ||
                      repCount > 100 ||
                      enteredLoad == null ||
                      !enteredLoad.isFinite ||
                      enteredLoad < 0 ||
                      (imperial ? enteredLoad * 0.45359237 : enteredLoad) >
                          1000 ||
                      (rpe.text.trim().isNotEmpty &&
                          (enteredRpe == null ||
                              !enteredRpe.isFinite ||
                              enteredRpe < 1 ||
                              enteredRpe > 10)) ||
                      notes.text.length > 500) {
                    dialogSetState(
                      () => validationError =
                          'Check the exercise, reps, load, RPE, and note.',
                    );
                    return;
                  }
                  Navigator.pop(context, true);
                },
                child: const Text('Save changes'),
              ),
            ],
          ),
        ),
      );
      if (confirmed != true || !mounted) return;
      final repsValue = int.parse(reps.text);
      final inputLoad = double.parse(load.text);
      final rpeValue = rpe.text.trim().isEmpty ? null : double.parse(rpe.text);
      await _mutate(
        () => ref
            .read(workoutRepositoryProvider)
            .editSet(
              uid,
              sessionId,
              set,
              exerciseName: exercise.text,
              reps: repsValue,
              loadKg: imperial ? inputLoad * 0.45359237 : inputLoad,
              setType: type,
              rpe: rpeValue,
              notes: notes.text,
            ),
        success: 'Set updated.',
      );
    } finally {
      exercise.dispose();
      reps.dispose();
      load.dispose();
      rpe.dispose();
      notes.dispose();
    }
  }

  Future<void> _removeSet(
    String uid,
    String sessionId,
    Map<String, dynamic> set,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Remove this set?'),
        content: const Text(
          'The set will be removed from this unfinished session.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Keep set'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Remove'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    await _mutate(
      () => ref.read(workoutRepositoryProvider).removeSet(uid, sessionId, set),
      success: 'Set removed.',
    );
  }

  @override
  Widget build(BuildContext context) {
    final active = ref.watch(activeWorkoutProvider);
    final user = ref.watch(authStateProvider).value;
    final units = ref.watch(currentProfileProvider).value?.units;
    final imperial = units?.name == 'imperial';
    return AppPage(
      appBar: AppBar(title: const Text('Train')),
      body: active.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => Center(
          child: Padding(
            padding: AppLayout.pagePadding(context),
            child: Text('Your session could not be loaded: $error'),
          ),
        ),
        data: (session) {
          if (session == null) {
            return ListView(
              padding: AppLayout.pagePadding(context),
              children: [
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(28),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Eyebrow('SHOW UP FOR YOURSELF'),
                        const SizedBox(height: 18),
                        Text(
                          'Your next good session.',
                          style: Theme.of(context).textTheme.headlineLarge,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          'A planned day, a favorite routine, or something spontaneous. Make this session yours.',
                          style: Theme.of(context).textTheme.bodyLarge
                              ?.copyWith(
                                color: Theme.of(context)
                                    .colorScheme
                                    .onSurfaceVariant,
                              ),
                        ),
                        const SizedBox(height: 24),
                        FilledButton.icon(
                          onPressed: _busy || user == null
                              ? null
                              : () => _mutate(() async {
                                  await ref
                                      .read(workoutRepositoryProvider)
                                      .start(user.uid);
                                }, success: 'Session started.'),
                          iconAlignment: IconAlignment.end,
                          icon: const Icon(Icons.arrow_forward, size: 18),
                          label: const Text('Start freestyle workout'),
                        ),
                        const SizedBox(height: 16),
                        const Row(
                          children: [
                            Icon(Icons.cloud_done_outlined, size: 16),
                            SizedBox(width: 8),
                            Expanded(
                              child: Text('Each set is saved as you log it.'),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                Text(
                  'Choose your starting point',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 12),
                AdaptivePanels(
                  minWidth: 240,
                  children: [
                    FeatureTile(
                      number: '01',
                      icon: Icons.calendar_month_outlined,
                      title: 'Follow your plan',
                      description: 'A little structure for the week ahead.',
                      onTap: () => context.push('/plan'),
                    ),
                    FeatureTile(
                      number: '02',
                      icon: Icons.bookmarks_outlined,
                      title: 'Return to a routine',
                      description: 'Your saved sessions, ready when you are.',
                      onTap: () => context.push('/routines'),
                    ),
                    FeatureTile(
                      number: '03',
                      icon: Icons.grid_view_outlined,
                      title: 'Explore movements',
                      description:
                          'Find exercises and reviewed technique cues.',
                      onTap: () => context.push('/exercises'),
                    ),
                    FeatureTile(
                      number: '04',
                      icon: Icons.directions_run_outlined,
                      title: 'Find your pace',
                      description: 'Head outdoors or log a cardio session.',
                      onTap: () => context.push('/cardio'),
                    ),
                  ],
                ),
              ],
            );
          }

          final sets = List<Map<String, dynamic>>.from(
            session.payload['sets'] as List? ?? const [],
          );
          final plannedExercises =
              (session.payload['plannedExercises'] as List? ?? const [])
                  .whereType<Map>()
                  .map((item) => Map<String, dynamic>.from(item))
                  .toList(growable: false);
          final started = session.startedAt;
          final pausedAt = _date(session.payload, 'pausedAt');
          final pausedSeconds =
              (session.payload['pausedSeconds'] as num?)?.toInt() ?? 0;
          final elapsedSeconds = started == null
              ? 0
              : (_clock.difference(started).inSeconds -
                        pausedSeconds -
                        (pausedAt == null
                            ? 0
                            : _clock.difference(pausedAt).inSeconds))
                    .clamp(0, 86400);
          final restDeadline = _date(session.payload, 'restTimerDeadline');
          final restRemaining = restDeadline == null
              ? 0
              : restDeadline.difference(_clock).inSeconds.clamp(0, 3600);
          final volumeKg = sets.fold<double>(
            0,
            (sum, set) =>
                sum +
                ((set['loadKg'] as num?)?.toDouble() ?? 0) *
                    ((set['reps'] as num?)?.toInt() ?? 0),
          );
          final volume = imperial ? volumeKg / 0.45359237 : volumeKg;
          final volumeUnit = imperial ? 'lb' : 'kg';

          return ListView(
            padding: AppLayout.pagePadding(context),
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.timer_outlined),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              _elapsedLabel(elapsedSeconds),
                              style: Theme.of(context).textTheme.headlineSmall,
                            ),
                          ),
                          if (session.hasPendingWrites)
                            const Chip(label: Text('Sync pending')),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        started == null
                            ? 'Session in progress'
                            : 'Started ${started.toLocal().toString().split('.').first}${pausedAt == null ? '' : ' · Paused'}',
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: _busy || user == null
                                  ? null
                                  : () => _mutate(() async {
                                      final repository = ref.read(
                                        workoutRepositoryProvider,
                                      );
                                      if (pausedAt == null) {
                                        await repository.pause(
                                          user.uid,
                                          session.id,
                                        );
                                      } else {
                                        await repository.resume(
                                          user.uid,
                                          session.id,
                                          pausedSeconds: DateTime.now()
                                              .difference(pausedAt)
                                              .inSeconds,
                                        );
                                      }
                                    }),
                              icon: Icon(
                                pausedAt == null
                                    ? Icons.pause
                                    : Icons.play_arrow,
                              ),
                              label: Text(
                                pausedAt == null ? 'Pause' : 'Resume',
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Volume ${volume.toStringAsFixed(1)} $volumeUnit · ${sets.length} sets',
                              textAlign: TextAlign.end,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              if (restDeadline != null) ...[
                const SizedBox(height: 12),
                Card(
                  color: Theme.of(context).colorScheme.secondaryContainer,
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Row(
                      children: [
                        const Icon(Icons.hourglass_bottom),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            restRemaining > 0
                                ? 'Rest · ${_elapsedLabel(restRemaining)}'
                                : 'Rest timer complete',
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                        ),
                        IconButton(
                          tooltip: 'Subtract 15 seconds',
                          onPressed: _busy || user == null
                              ? null
                              : () => _adjustRest(
                                  user.uid,
                                  session.id,
                                  restDeadline,
                                  -15,
                                ),
                          icon: const Icon(Icons.remove_circle_outline),
                        ),
                        IconButton(
                          tooltip: 'Add 15 seconds',
                          onPressed: _busy || user == null
                              ? null
                              : () => _adjustRest(
                                  user.uid,
                                  session.id,
                                  restDeadline,
                                  15,
                                ),
                          icon: const Icon(Icons.add_circle_outline),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 16),
              Text('Log a set', style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 10),
              if (plannedExercises.isNotEmpty) ...[
                Text(
                  'Planned exercises',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                for (final exercise in plannedExercises)
                  Card(
                    child: ListTile(
                      title: Text(
                        exercise['exerciseName'] as String? ??
                            exercise['exerciseId'] as String? ??
                            'Exercise',
                      ),
                      subtitle: Text(
                        [
                          if (exercise['sets'] != null)
                            '${exercise['sets']} planned sets',
                          if (exercise['repMin'] != null)
                            '${exercise['repMin']}–${exercise['repMax'] ?? exercise['repMin']} reps',
                          if (exercise['durationSeconds'] != null)
                            '${exercise['durationSeconds']} sec',
                          if ((exercise['loadSelectionGuidance'] as String? ??
                                  '')
                              .isNotEmpty)
                            exercise['loadSelectionGuidance'] as String,
                        ].join(' · '),
                      ),
                      trailing: Wrap(
                        spacing: 0,
                        children: [
                          IconButton(
                            tooltip: 'View technique and animation',
                            icon: const Icon(Icons.play_circle_outline),
                            onPressed: () => _showExerciseTechnique(exercise),
                          ),
                          IconButton(
                            tooltip: 'Use this exercise',
                            icon: const Icon(Icons.north_west),
                            onPressed: () {
                              _exercise.text =
                                  exercise['exerciseName'] as String? ??
                                  exercise['exerciseId'] as String? ??
                                  '';
                              _reps.text =
                                  exercise['repMin']?.toString() ?? '8';
                              final loadKg =
                                  (exercise['startingLoadKg'] as num?)
                                      ?.toDouble() ??
                                  0;
                              _load.text =
                                  (imperial ? loadKg / 0.45359237 : loadKg)
                                      .toStringAsFixed(1);
                              setState(() {});
                            },
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
              TextField(
                controller: _exercise,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(labelText: 'Exercise name'),
              ),
              const SizedBox(height: 10),
              AdaptivePanels(
                minWidth: 220,
                gap: 12,
                children: [
                  TextField(
                    controller: _reps,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'Reps'),
                  ),
                  TextField(
                    controller: _load,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: InputDecoration(
                      labelText: 'Load (${imperial ? 'lb' : 'kg'})',
                    ),
                  ),
                  DropdownButtonFormField<String>(
                    isExpanded: true,
                    value: _setType,
                    decoration: const InputDecoration(labelText: 'Set type'),
                    items: const [
                      DropdownMenuItem(value: 'warmup', child: Text('Warm-up')),
                      DropdownMenuItem(
                        value: 'working',
                        child: Text('Working'),
                      ),
                      DropdownMenuItem(value: 'drop', child: Text('Drop')),
                      DropdownMenuItem(
                        value: 'failure',
                        child: Text('Failure'),
                      ),
                    ],
                    onChanged: (value) =>
                        setState(() => _setType = value ?? _setType),
                  ),
                  TextField(
                    controller: _rpe,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: const InputDecoration(
                      labelText: 'RPE (optional)',
                      hintText: '1–10',
                    ),
                  ),
                  DropdownButtonFormField<int>(
                    isExpanded: true,
                    value: _restSeconds,
                    decoration: const InputDecoration(labelText: 'Rest timer'),
                    items: const [
                      DropdownMenuItem(value: 0, child: Text('Off')),
                      DropdownMenuItem(value: 60, child: Text('60 sec')),
                      DropdownMenuItem(value: 90, child: Text('90 sec')),
                      DropdownMenuItem(value: 120, child: Text('2 min')),
                      DropdownMenuItem(value: 180, child: Text('3 min')),
                      DropdownMenuItem(value: 240, child: Text('4 min')),
                    ],
                    onChanged: (value) =>
                        setState(() => _restSeconds = value ?? 90),
                  ),
                  TextField(
                    controller: _notes,
                    maxLength: 500,
                    decoration: const InputDecoration(
                      labelText: 'Set note (optional)',
                      counterText: '',
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: _busy || user == null || pausedAt != null
                    ? null
                    : () {
                        final reps = int.tryParse(_reps.text);
                        final inputLoad = double.tryParse(_load.text);
                        final rpe = _rpe.text.trim().isEmpty
                            ? null
                            : double.tryParse(_rpe.text);
                        if (reps == null ||
                            inputLoad == null ||
                            (_rpe.text.trim().isNotEmpty && rpe == null)) {
                          setState(
                            () => _error =
                                'Enter valid reps, load, and optional RPE.',
                          );
                          return;
                        }
                        final loadKg = imperial
                            ? inputLoad * 0.45359237
                            : inputLoad;
                        _mutate(() async {
                          await ref
                              .read(workoutRepositoryProvider)
                              .addSet(
                                user.uid,
                                session.id,
                                exerciseName: _exercise.text,
                                reps: reps,
                                loadKg: loadKg,
                                setType: _setType,
                                rpe: rpe,
                                notes: _notes.text,
                                restSeconds: _restSeconds,
                              );
                          await HapticFeedback.mediumImpact();
                          _notes.clear();
                        }, success: 'Set saved.');
                      },
                icon: const Icon(Icons.add),
                label: const Text('Save set'),
              ),
              if (pausedAt != null)
                const Padding(
                  padding: EdgeInsets.only(top: 8),
                  child: Text('Resume the session to log another set.'),
                ),
              if (_error != null)
                Padding(
                  padding: const EdgeInsets.all(8),
                  child: Text(
                    _error!,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                ),
              const SizedBox(height: 22),
              Text(
                'Completed sets · ${sets.length}',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              if (sets.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 22),
                  child: Text(
                    'No sets yet. Add a set above when you are ready.',
                  ),
                ),
              for (final set in sets.reversed)
                Card(
                  child: ListTile(
                    leading: const Icon(Icons.check_circle_outline),
                    title: Text(
                      '${set['exerciseName']} · ${set['setType'] ?? 'working'}',
                    ),
                    subtitle: Text(
                      '${set['reps']} reps · ${((set['loadKg'] as num?)?.toDouble() ?? 0).toStringAsFixed(1)} kg${set['rpe'] == null ? '' : ' · RPE ${set['rpe']}'}${set['notes'] == null ? '' : '\n${set['notes']}'}',
                    ),
                    isThreeLine: set['notes'] != null,
                    trailing: user == null
                        ? const Icon(Icons.check)
                        : PopupMenuButton<String>(
                            tooltip: 'Set options',
                            onSelected: (value) {
                              if (value == 'edit')
                                _editSet(user.uid, session.id, set, imperial);
                              if (value == 'remove')
                                _removeSet(user.uid, session.id, set);
                            },
                            itemBuilder: (_) => const [
                              PopupMenuItem(
                                value: 'edit',
                                child: Text('Edit set'),
                              ),
                              PopupMenuItem(
                                value: 'remove',
                                child: Text('Remove set'),
                              ),
                            ],
                          ),
                  ),
                ),
              const SizedBox(height: 18),
              FilledButton(
                onPressed: _busy || user == null
                    ? null
                    : () => _mutate(() async {
                        await ref
                            .read(workoutRepositoryProvider)
                            .finish(user.uid, session.id);
                        ref.invalidate(recentWorkoutsProvider);
                      }, success: 'Workout saved to your history.'),
                child: const Text('Finish and save'),
              ),
              TextButton(
                onPressed: _busy || user == null
                    ? null
                    : () async {
                        final confirm = await showDialog<bool>(
                          context: context,
                          builder: (context) => AlertDialog(
                            title: const Text('Discard this session?'),
                            content: const Text(
                              'Logged sets in this unfinished session will be deleted.',
                            ),
                            actions: [
                              TextButton(
                                onPressed: () => Navigator.pop(context, false),
                                child: const Text('Keep training'),
                              ),
                              FilledButton(
                                onPressed: () => Navigator.pop(context, true),
                                child: const Text('Discard'),
                              ),
                            ],
                          ),
                        );
                        if (confirm == true)
                          await _mutate(
                            () => ref
                                .read(workoutRepositoryProvider)
                                .discard(user.uid, session.id),
                            success: 'Session discarded.',
                          );
                      },
                child: const Text('Discard session'),
              ),
            ],
          );
        },
      ),
    );
  }
}
