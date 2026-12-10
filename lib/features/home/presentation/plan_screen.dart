import '../../../core/widgets/premium_layout.dart';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:collection/collection.dart';
import 'package:go_router/go_router.dart';

import '../../../core/config/ai_error_message.dart';
import '../../../core/errors/app_failure.dart';
import '../../../core/time/training_date.dart';
import '../../../core/widgets/async_value_view.dart';
import '../../auth/presentation/auth_providers.dart';
import '../../plans/data/plan_repository.dart';
import '../../plans/domain/training_plan_calendar.dart';
import '../../plans/presentation/plan_providers.dart';
import '../../profile/domain/user_profile.dart';
import '../../profile/presentation/profile_providers.dart';
import '../../workouts/presentation/workout_providers.dart';

class PlanScreen extends ConsumerStatefulWidget {
  const PlanScreen({super.key});
  @override
  ConsumerState<PlanScreen> createState() => _PlanScreenState();
}

class _PlanScreenState extends ConsumerState<PlanScreen> {
  int _duration = 4;
  bool _busy = false;
  bool _useAi = false;
  String? _message;
  bool _messageIsError = false;
  int? _calendarWeek;

  Future<void> _generate(UserProfile profile, String uid) async {
    setState(() {
      _busy = true;
      _message = null;
    });
    try {
      await ref
          .read(planGenerationServiceProvider)
          .generate(
            uid: uid,
            profile: profile,
            durationWeeks: _duration,
            useAi: _useAi,
          );
      ref.invalidate(currentPlansProvider);
      if (mounted)
        setState(() {
          _message = 'Your plan is ready. Review the sessions below, then accept it to start.';
          _messageIsError = false;
        });
    } on AppFailure catch (error) {
      if (mounted)
        setState(() {
          _message = error.message;
          _messageIsError = true;
        });
    } catch (error) {
      if (mounted)
        setState(() {
          _message = _useAi
              ? 'AI plan generation failed: ${aiErrorMessage(error)}'
              : 'Plan creation failed: ${aiErrorMessage(error)}';
          _messageIsError = true;
        });
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _accept(String uid, PlanRecord plan) async {
    setState(() {
      _busy = true;
      _message = null;
    });
    try {
      await ref
          .read(planRepositoryProvider)
          .accept(uid, plan.id, plan.revision);
      ref.invalidate(currentPlansProvider);
      if (mounted)
        setState(() {
          _message = 'Plan accepted and made active.';
          _messageIsError = false;
        });
    } catch (_) {
      if (mounted)
        setState(() {
          _message = 'The plan could not be accepted. Check your connection and reload to review its latest version.';
          _messageIsError = true;
        });
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final profileAsync = ref.watch(currentProfileProvider);
    final user = ref.watch(authStateProvider).value;
    return AppPage(
      appBar: AppBar(title: const Text('Training plan')),
      body: AsyncValueView(
        value: profileAsync,
        retry: () => ref.invalidate(currentProfileProvider),
        data: (profile) {
          if (profile == null)
            return const Center(
              child: Text('Complete your profile to plan training.'),
            );
          final plans = ref.watch(currentPlansProvider);
          final blocked =
              profile.readinessFlag || !profile.readinessAcknowledged;
          return ListView(
            padding: AppLayout.pagePadding(context),
            children: [
              Text(
                'A plan that fits your week',
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              const SizedBox(height: 8),
              const Text(
                'Choose a program length. Your profile supplies the schedule and equipment; review every session before accepting.',
              ),
              const SizedBox(height: 16),
              if (blocked)
                const _StatusCard(
                  icon: Icons.health_and_safety_outlined,
                  text: 'Training plans are paused by your readiness check. You can still log activities and review your profile.',
                ),
              if (!blocked && !profile.aiProcessingConsent)
                const _StatusCard(
                  icon: Icons.privacy_tip_outlined,
                  text: 'Template plans work without AI. Turn on AI coaching in Settings only if you want AI personalization.',
                ),
              if (!blocked)
                Card(
                  child: Padding(
                    padding: AppLayout.pagePadding(context),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Build your program',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            for (final weeks in [4, 6, 8, 12])
                              ChoiceChip(
                                label: Text('$weeks weeks'),
                                selected: _duration == weeks,
                                onSelected: _busy
                                    ? null
                                    : (_) => setState(() => _duration = weeks),
                              ),
                          ],
                        ),
                        const SizedBox(height: 18),
                        if (profile.aiProcessingConsent)
                          SwitchListTile(
                            contentPadding: EdgeInsets.zero,
                            value: _useAi,
                            onChanged: _busy
                                ? null
                                : (value) => setState(() => _useAi = value),
                            title: const Text('Personalize with AI'),
                            subtitle: const Text(
                              'Optional. Uses your AI allowance and sends your profile for this request.',
                            ),
                          ),
                        const SizedBox(height: 14),
                        FilledButton.icon(
                          onPressed: _busy || user == null
                              ? null
                              : () => _generate(profile, user.uid),
                          icon: Icon(
                            _useAi
                                ? Icons.auto_awesome_rounded
                                : Icons.add_rounded,
                          ),
                          label: Text(
                            _busy
                                ? 'Creating your plan…'
                                : (_useAi
                                      ? 'Create AI plan'
                                      : 'Create free plan'),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          _useAi
                              ? 'AI uses your selected profile details for this request. Review the proposal before accepting.'
                              : 'A template is created on your device without an AI call. Review and accept it before training.',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                ),
              if (_message != null)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  child: Text(
                    _message!,
                    style: TextStyle(
                      color: _messageIsError
                          ? Theme.of(context).colorScheme.error
                          : Theme.of(context).colorScheme.primary,
                    ),
                  ),
                ),
              const SizedBox(height: 16),
              Text(
                'Saved plans',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 8),
              AsyncValueView(
                value: plans,
                retry: () => ref.invalidate(currentPlansProvider),
                data: (items) {
                  if (items.isEmpty)
                    return const Card(
                      child: Padding(
                        padding: EdgeInsets.all(20),
                        child: Text('No plan proposals or accepted plans yet.'),
                      ),
                    );
                  final active = items
                      .where((item) => item.status == 'accepted')
                      .firstOrNull;
                  return Column(
                    children: [
                      if (active != null)
                        _todayCard(
                          context,
                          active,
                          user?.uid,
                          allowPrescription: !blocked,
                        ),
                      for (final item in items)
                        _PlanCard(
                          record: item,
                          busy: _busy,
                          onAccept: user == null
                              ? null
                              : () => _accept(user.uid, item),
                        ),
                    ],
                  );
                },
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _todayCard(
    BuildContext context,
    PlanRecord plan,
    String? uid, {
    required bool allowPrescription,
  }) {
    final start = TrainingPlanCalendar.parseDate(
      plan.payload['startLocalDate'],
    );
    final today = TrainingDate.todayIn(plan.payload['timezoneId'] as String?);
    final duration = (plan.payload['durationWeeks'] as num?)?.toInt() ?? 0;
    final day = TrainingPlanCalendar.dayFor(plan.payload, today);
    final todayOffset = start == null ? -1 : today.difference(start).inDays;
    final currentWeek = todayOffset >= 0 && todayOffset < duration * 7
        ? todayOffset ~/ 7
        : 0;
    final selectedWeek = (_calendarWeek ?? currentWeek)
        .clamp(0, duration > 0 ? duration - 1 : 0)
        .toInt();
    final weekStart = start?.add(Duration(days: selectedWeek * 7));
    return Card(
      color: Theme.of(context).colorScheme.primaryContainer,
      child: Padding(
        padding: AppLayout.pagePadding(context),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Active plan · today',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            if (day == null)
              Text(
                start == null
                    ? 'The plan calendar is unavailable. Review the saved plan below.'
                    : 'This plan begins ${_formatDate(start)}. You can log another activity until it starts.',
              ),
            if (day != null) ...[
              if (!allowPrescription)
                const _StatusCard(
                  icon: Icons.health_and_safety_outlined,
                  text: 'Your current readiness status blocks prescriptive training. You can keep logging non-prescriptive activities while you review your profile.',
                ),
              Text(
                day['type'] == 'rest'
                    ? 'Rest and recovery'
                    : day['focus'] as String? ?? 'Training focus',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 4),
              Text(
                '${day['estimatedMinutes'] ?? 0} min · ${day['type'] ?? 'training'}',
              ),
              if ((day['rationale'] as String? ?? '').isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(day['rationale'] as String),
                ),
              const SizedBox(height: 8),
              for (final exercise in (day['exercises'] as List? ?? const []))
                if (exercise is Map)
                  ListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.fitness_center),
                    title: Text(
                      exercise['exerciseName'] as String? ??
                          exercise['exerciseId'] as String? ??
                          'Exercise',
                    ),
                    subtitle: Text(
                      '${exercise['sets'] ?? 0} sets · ${exercise['repMin'] ?? '?'}–${exercise['repMax'] ?? '?'} reps',
                    ),
                  ),
              if (allowPrescription &&
                  day['type'] != 'rest' &&
                  (day['exercises'] as List? ?? const []).isNotEmpty)
                FilledButton.icon(
                  onPressed: _busy || uid == null
                      ? null
                      : () async {
                          final exercises = List<Map<String, dynamic>>.from(
                            (day['exercises'] as List).map(
                              (item) => Map<String, dynamic>.from(item as Map),
                            ),
                          );
                          final version =
                              (plan.payload['planVersion'] as num?)?.toInt() ??
                              plan.revision;
                          try {
                            await ref
                                .read(workoutRepositoryProvider)
                                .start(
                                  uid,
                                  planId: plan.id,
                                  planVersion: version,
                                  exerciseIds: exercises
                                      .map(
                                        (item) => item['exerciseId'] as String,
                                      )
                                      .toList(),
                                  plannedExercises: exercises,
                                  planSnapshot: {
                                    'planId': plan.id,
                                    'planVersion': version,
                                    'localDate': _formatDate(today),
                                    'day': day,
                                  },
                                );
                            ref.invalidate(activeWorkoutProvider);
                            if (context.mounted) context.go('/train');
                          } catch (error) {
                            if (context.mounted)
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    'Could not start the planned session: $error',
                                  ),
                                ),
                              );
                          }
                        },
                  icon: const Icon(Icons.play_arrow),
                  label: const Text('Start planned workout'),
                ),
            ],
            if (start != null && duration > 0) ...[
              const Divider(height: 28),
              Row(
                children: [
                  Text(
                    'Week ${selectedWeek + 1} of $duration',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const Spacer(),
                  IconButton(
                    tooltip: 'Previous plan week',
                    onPressed: selectedWeek == 0
                        ? null
                        : () =>
                              setState(() => _calendarWeek = selectedWeek - 1),
                    icon: const Icon(Icons.chevron_left),
                  ),
                  IconButton(
                    tooltip: 'Next plan week',
                    onPressed: selectedWeek >= duration - 1
                        ? null
                        : () =>
                              setState(() => _calendarWeek = selectedWeek + 1),
                    icon: const Icon(Icons.chevron_right),
                  ),
                ],
              ),
              for (var offset = 0; offset < 7; offset++)
                if (weekStart != null)
                  _calendarDay(
                    context,
                    plan,
                    uid,
                    weekStart.add(Duration(days: offset)),
                    today,
                  ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _calendarDay(
    BuildContext context,
    PlanRecord plan,
    String? uid,
    DateTime date,
    DateTime today,
  ) {
    final day = TrainingPlanCalendar.dayFor(plan.payload, date);
    if (day == null) return const SizedBox.shrink();
    final isFuture =
        TrainingPlanCalendar.dateKey(date)
            .compareTo(TrainingPlanCalendar.dateKey(today)) >=
        0;
    final canEdit =
        isFuture &&
        day['type'] != 'rest' &&
        plan.status == 'accepted' &&
        !plan.pending &&
        !_busy;
    return ListTile(
      dense: true,
      contentPadding: EdgeInsets.zero,
      leading: Icon(
        day['type'] == 'rest' ? Icons.self_improvement : Icons.fitness_center,
      ),
      title: Text(
        '${_weekday(date.weekday)} · ${date.month}/${date.day} · ${day['focus'] ?? day['type']}',
      ),
      subtitle: Text('${day['type']} · ${day['estimatedMinutes'] ?? 0} min'),
      trailing: canEdit
          ? PopupMenuButton<String>(
              tooltip: 'Edit this training day',
              onSelected: (value) {
                if (value == 'skip' && uid != null)
                  _skipDay(uid, plan, date, today);
                if (value == 'move' && uid != null)
                  _moveDay(uid, plan, date, today);
              },
              itemBuilder: (_) => const [
                PopupMenuItem(value: 'skip', child: Text('Skip this day')),
                PopupMenuItem(value: 'move', child: Text('Move or swap day')),
              ],
            )
          : null,
    );
  }

  Future<void> _skipDay(
    String uid,
    PlanRecord plan,
    DateTime date,
    DateTime today,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Skip this training day?'),
        content: Text(
          'The scheduled session on ${_formatDate(date)} will become a rest day in a new plan version.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Keep session'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Skip day'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    try {
      final overrides = TrainingPlanCalendar.skip(
        plan: plan.payload,
        current: TrainingPlanCalendar.overridesFrom(plan.payload),
        date: date,
        today: today,
      );
      await _saveCalendarRevision(uid, plan, overrides);
    } catch (error) {
      _showCalendarError(error);
    }
  }

  Future<void> _moveDay(
    String uid,
    PlanRecord plan,
    DateTime from,
    DateTime today,
  ) async {
    final start = TrainingPlanCalendar.parseDate(
      plan.payload['startLocalDate'],
    );
    final duration = (plan.payload['durationWeeks'] as num?)?.toInt() ?? 0;
    if (start == null) return;
    final destinations = <DateTime>[];
    for (var offset = 0; offset < duration * 7; offset++) {
      final date = start.add(Duration(days: offset));
      if (TrainingPlanCalendar.dateKey(date) ==
              TrainingPlanCalendar.dateKey(from) ||
          TrainingPlanCalendar.dateKey(date)
                  .compareTo(TrainingPlanCalendar.dateKey(today)) <
              0)
        continue;
      if (TrainingPlanCalendar.dayFor(plan.payload, date) != null)
        destinations.add(date);
    }
    final to = await showModalBottomSheet<DateTime>(
      context: context,
      isScrollControlled: true,
      builder: (context) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            const ListTile(
              title: Text('Choose a date'),
              subtitle: Text(
                'Rest days receive the session; training days exchange sessions.',
              ),
            ),
            for (final date in destinations)
              Builder(
                builder: (context) {
                  final target = TrainingPlanCalendar.dayFor(
                    plan.payload,
                    date,
                  )!;
                  return ListTile(
                    leading: Icon(
                      target['type'] == 'rest'
                          ? Icons.move_down
                          : Icons.swap_horiz,
                    ),
                    title: Text(
                      '${_weekday(date.weekday)} · ${_formatDate(date)}',
                    ),
                    subtitle: Text(
                      target['type'] == 'rest'
                          ? 'Move to this rest day'
                          : 'Swap with ${target['focus'] ?? 'this session'}',
                    ),
                    onTap: () => Navigator.pop(context, date),
                  );
                },
              ),
          ],
        ),
      ),
    );
    if (to == null || !mounted) return;
    try {
      final target = TrainingPlanCalendar.dayFor(plan.payload, to)!;
      final overrides = TrainingPlanCalendar.move(
        plan: plan.payload,
        current: TrainingPlanCalendar.overridesFrom(plan.payload),
        from: from,
        to: to,
        today: today,
        swap: target['type'] != 'rest',
      );
      await _saveCalendarRevision(uid, plan, overrides);
    } catch (error) {
      _showCalendarError(error);
    }
  }

  Future<void> _saveCalendarRevision(
    String uid,
    PlanRecord plan,
    Map<String, Map<String, dynamic>> overrides,
  ) async {
    setState(() {
      _busy = true;
      _message = null;
    });
    try {
      await ref
          .read(planRepositoryProvider)
          .reviseCalendar(
            uid: uid,
            planId: plan.id,
            expectedRevision: plan.revision,
            overrides: overrides,
          );
      ref.invalidate(currentPlansProvider);
      if (mounted)
        setState(() {
          _message = 'Calendar saved as a new plan version.';
          _messageIsError = false;
          _calendarWeek = null;
        });
    } catch (error) {
      if (mounted)
        setState(() {
          _message =
              'Calendar could not be saved. Reload and review the latest active plan. $error';
          _messageIsError = true;
        });
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _showCalendarError(Object error) {
    if (mounted)
      setState(() {
        _message = 'Calendar change could not be applied: $error';
        _messageIsError = true;
      });
  }

  String _formatDate(DateTime date) =>
      '${date.year.toString().padLeft(4, '0')}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';

  String _weekday(int day) =>
      const ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'][day - 1];
}

class _StatusCard extends StatelessWidget {
  const _StatusCard({required this.icon, required this.text});
  final IconData icon;
  final String text;
  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: AppLayout.pagePadding(context),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon),
          const SizedBox(width: 12),
          Expanded(child: Text(text)),
        ],
      ),
    ),
  );
}

class _PlanCard extends StatelessWidget {
  const _PlanCard({
    required this.record,
    required this.busy,
    required this.onAccept,
  });
  final PlanRecord record;
  final bool busy;
  final VoidCallback? onAccept;
  @override
  Widget build(BuildContext context) {
    final weeks = record.payload['weeks'] as List? ?? const [];
    final days = weeks.isEmpty
        ? const <dynamic>[]
        : (weeks.first as Map)['days'] as List? ?? const [];
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: AppLayout.pagePadding(context),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    record.payload['name'] as String? ?? 'Training plan',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ),
                Chip(label: Text(record.status)),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              '${record.payload['durationWeeks'] ?? '?'} weeks · ${record.payload['split'] ?? 'program'}',
            ),
            const SizedBox(height: 8),
            Text(record.payload['rationale'] as String? ?? ''),
            if (record.pending)
              const Padding(
                padding: EdgeInsets.only(top: 8),
                child: Text('Waiting to sync'),
              ),
            const SizedBox(height: 12),
            for (final day in days)
              ListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                leading: Icon(
                  day['type'] == 'rest'
                      ? Icons.self_improvement
                      : Icons.fitness_center,
                ),
                title: Text('Day ${day['dayOfWeek']}: ${day['focus']}'),
                subtitle: Text(
                  '${day['type']} · ${day['estimatedMinutes']} min',
                ),
              ),
            if (record.status == 'proposed')
              FilledButton(
                onPressed: busy || record.pending ? null : onAccept,
                child: const Text('Accept and make active'),
              ),
          ],
        ),
      ),
    );
  }
}
