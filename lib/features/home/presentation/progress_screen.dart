import '../../../core/widgets/premium_layout.dart';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../auth/presentation/auth_providers.dart';
import '../../body/presentation/body_providers.dart';
import '../../cardio/presentation/cardio_providers.dart';
import '../../habits/presentation/habit_providers.dart';
import '../../nutrition/presentation/nutrition_providers.dart';
import '../../workouts/data/workout_repository.dart';
import '../../workouts/domain/workout_analytics.dart';
import '../../workouts/presentation/workout_providers.dart';

class ProgressScreen extends ConsumerWidget {
  const ProgressScreen({super.key});

  String _date(DateTime value) =>
      '${value.year.toString().padLeft(4, '0')}-${value.month.toString().padLeft(2, '0')}-${value.day.toString().padLeft(2, '0')}';

  DateTime _calendarDay(DateTime value) =>
      DateTime(value.year, value.month, value.day);

  Future<void> _deleteWorkout(
    BuildContext context,
    WidgetRef ref,
    String uid,
    WorkoutEntry workout,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete workout?'),
        content: const Text(
          'This removes the workout from your account and progress summaries.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Keep workout'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await ref.read(workoutRepositoryProvider).deleteWorkout(uid, workout.id);
      ref.invalidate(recentWorkoutsProvider);
    } catch (error) {
      if (context.mounted)
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Workout could not be deleted: $error')),
        );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final workouts = ref.watch(recentWorkoutsProvider);
    final cardio = ref.watch(recentCardioEntriesProvider);
    final body = ref.watch(bodyMetricsProvider);
    final nutrition = ref.watch(recentNutritionDaysProvider);
    final habits = ref.watch(authStateProvider).value?.uid;
    final habitLogs = habits == null
        ? null
        : ref.watch(habitCheckInsProvider(habits));
    final now = DateTime.now();
    final today = _date(now);
    final weekStart = _date(
      DateTime(now.year, now.month, now.day).subtract(const Duration(days: 6)),
    );
    final todayDay = _calendarDay(now);
    final weekStartDay = todayDay.subtract(const Duration(days: 6));

    return AppPage(
      appBar: AppBar(title: const Text('Progress')),
      body: ListView(
        padding: AppLayout.pagePadding(context),
        children: [
          Text(
            'Your progress',
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: () => context.go('/insights'),
              icon: const Icon(Icons.auto_awesome_outlined),
              label: const Text('Weekly reviews and insights'),
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Every summary below uses records saved to your account. Empty dates are left unmeasured.',
          ),
          const SizedBox(height: 14),
          workouts.when(
            loading: () => const LinearProgressIndicator(),
            error: (error, _) => _ErrorCard(
              message: 'Training history could not be loaded: $error',
              onRetry: () => ref.invalidate(recentWorkoutsProvider),
            ),
            data: (items) {
              final totalSets = items.fold<int>(
                0,
                (sum, item) =>
                    sum + (item.payload['sets'] as List? ?? const []).length,
              );
              final totalVolume = items.fold<double>(
                0,
                (sum, item) =>
                    sum +
                    WorkoutAnalytics.volumeKg(
                      (item.payload['sets'] as List? ?? const [])
                          .whereType<Map>()
                          .map((set) => Map<String, dynamic>.from(set)),
                    ),
              );
              final strengthRecords = WorkoutAnalytics.recordsFrom(items);
              final currentSessions = items
                  .where(
                    (item) =>
                        item.startedAt != null &&
                        !_calendarDay(item.startedAt!.toLocal())
                            .isBefore(weekStartDay) &&
                        !_calendarDay(item.startedAt!.toLocal())
                            .isAfter(todayDay),
                  )
                  .length;
              final priorStart = todayDay.subtract(const Duration(days: 13));
              final previousSessions = items
                  .where(
                    (item) =>
                        item.startedAt != null &&
                        !_calendarDay(item.startedAt!.toLocal())
                            .isBefore(priorStart) &&
                        _calendarDay(item.startedAt!.toLocal())
                            .isBefore(weekStartDay),
                  )
                  .length;
              final insight = items.isEmpty
                  ? 'There is not enough training history for a weekly comparison yet.'
                  : currentSessions == previousSessions
                  ? 'You logged $currentSessions workouts this week, the same count as the previous seven days.'
                  : currentSessions > previousSessions
                  ? 'You logged $currentSessions workouts this week, up from $previousSessions in the previous seven days.'
                  : 'You logged $currentSessions workouts this week, down from $previousSessions in the previous seven days. Choose a manageable next session if it fits your week.';
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Strength',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 8),
                  if (items.isEmpty)
                    const _EmptyCard(
                      message: 'No completed workouts yet. Log a session to build your strength history.',
                    )
                  else ...[
                    AdaptivePanels(
                      minWidth: 150,
                      gap: 12,
                      children: [
                        MetricTile(
                          label: 'Sessions saved',
                          value:
                              '${items.length}${items.length == 100 ? '+' : ''}',
                        ),
                        MetricTile(label: 'Sets logged', value: '$totalSets'),
                        MetricTile(
                          label: 'Volume',
                          value: '${(totalVolume / 1000).toStringAsFixed(1)} t',
                        ),
                      ],
                    ),
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Last 7 days · $currentSessions sessions',
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                            const SizedBox(height: 6),
                            Text(insight),
                            const SizedBox(height: 8),
                            Text(
                              'Comparison uses the most recent 100 saved strength sessions.',
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          ],
                        ),
                      ),
                    ),
                    if (strengthRecords.any(
                      (record) => record.estimatedOneRepMaxKg != null,
                    ))
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Strength records',
                                style: Theme.of(context).textTheme.titleMedium,
                              ),
                              const SizedBox(height: 4),
                              const Text(
                                'Estimated 1RM uses working sets of 1–15 reps; it is an estimate, not a tested maximum.',
                              ),
                              const SizedBox(height: 8),
                              for (final record
                                  in strengthRecords
                                      .where(
                                        (item) =>
                                            item.estimatedOneRepMaxKg != null,
                                      )
                                      .take(5))
                                ListTile(
                                  contentPadding: EdgeInsets.zero,
                                  dense: true,
                                  title: Text(record.exerciseName),
                                  subtitle: Text(
                                    '${record.sessionCount} sessions · best logged load ${record.bestLoadKg!.toStringAsFixed(1)} kg',
                                  ),
                                  trailing: Text(
                                    '${record.estimatedOneRepMaxKg!.toStringAsFixed(1)} kg\ne1RM',
                                    textAlign: TextAlign.end,
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                    for (final item in items.take(8))
                      Card(
                        child: ExpansionTile(
                          title: Text(
                            item.startedAt
                                    ?.toLocal()
                                    .toString()
                                    .split('.')
                                    .first ??
                                'Workout date unavailable',
                          ),
                          subtitle: Text(
                            '${(item.payload['sets'] as List? ?? const []).length} logged sets${item.hasPendingWrites ? ' · Sync pending' : ''}',
                          ),
                          trailing: PopupMenuButton<String>(
                            tooltip: 'Workout options',
                            onSelected: (value) {
                              if (value == 'delete' && habits != null)
                                _deleteWorkout(context, ref, habits, item);
                            },
                            itemBuilder: (_) => const [
                              PopupMenuItem(
                                value: 'delete',
                                child: Text('Delete workout'),
                              ),
                            ],
                          ),
                          children: [
                            for (final set
                                in (item.payload['sets'] as List? ?? const []))
                              ListTile(
                                title: Text('${set['exerciseName']}'),
                                subtitle: Text(
                                  '${set['reps']} reps · ${(set['loadKg'] as num? ?? 0).toStringAsFixed(1)} kg${set['rpe'] == null ? '' : ' · RPE ${set['rpe']}'}',
                                ),
                              ),
                          ],
                        ),
                      ),
                  ],
                  const SizedBox(height: 8),
                  Text(
                    'Milestones',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    children: [
                      _Milestone(
                        label: 'First workout',
                        earned: items.isNotEmpty,
                      ),
                      _Milestone(
                        label: '10 sessions',
                        earned: items.length >= 10,
                      ),
                      _Milestone(
                        label: '50 sessions',
                        earned: items.length >= 50,
                      ),
                      _Milestone(
                        label: '100 sessions',
                        earned: items.length >= 100,
                      ),
                    ],
                  ),
                ],
              );
            },
          ),
          const SizedBox(height: 18),
          Text('Cardio', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 8),
          cardio.when(
            loading: () => const LinearProgressIndicator(),
            error: (error, _) => _ErrorCard(
              message: 'Cardio history could not be loaded: $error',
              onRetry: () => ref.invalidate(recentCardioEntriesProvider),
            ),
            data: (items) {
              final week = items
                  .where(
                    (item) =>
                        item.localDate.compareTo(weekStart) >= 0 &&
                        item.localDate.compareTo(today) <= 0,
                  )
                  .toList();
              final seconds = week.fold<int>(
                0,
                (sum, item) => sum + item.durationSeconds,
              );
              final distance = week.fold<double>(
                0,
                (sum, item) => sum + (item.distanceKm ?? 0),
              );
              final fiveK = items.any(
                (item) =>
                    item.distanceKm != null &&
                    item.distanceKm! >= 5 &&
                    item.modality == 'running',
              );
              if (items.isEmpty)
                return _EmptyCard(
                  message: 'No cardio sessions yet.',
                  action: () => context.go('/cardio'),
                  actionLabel: 'Log cardio',
                );
              return Column(
                children: [
                  AdaptivePanels(
                    minWidth: 150,
                    gap: 12,
                    children: [
                      MetricTile(
                        label: 'Activities this week',
                        value: '${week.length}',
                      ),
                      MetricTile(
                        label: 'Time',
                        value: '${(seconds / 60).round()} min',
                      ),
                      MetricTile(
                        label: 'Distance',
                        value: '${distance.toStringAsFixed(1)} km',
                      ),
                    ],
                  ),
                  if (fiveK)
                    const _Milestone(label: 'Recorded 5 km run', earned: true),
                  for (final item in items.take(5))
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.directions_run),
                      title: Text('${item.modality} · ${item.localDate}'),
                      subtitle: Text(
                        '${(item.durationSeconds / 60).round()} min${item.distanceKm == null ? '' : ' · ${item.distanceKm!.toStringAsFixed(2)} km'}${item.source == 'gps' ? ' · GPS route' : ' · manual'}',
                      ),
                    ),
                ],
              );
            },
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              Expanded(
                child: Text(
                  'Body',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ),
              TextButton(
                onPressed: () => context.go('/body'),
                child: const Text('Open'),
              ),
            ],
          ),
          body.when(
            loading: () => const LinearProgressIndicator(),
            error: (error, _) => _ErrorCard(
              message: 'Body records could not be loaded: $error',
              onRetry: () => ref.invalidate(bodyMetricsProvider),
            ),
            data: (items) {
              final latest = items.firstOrNullWhere(
                (item) => item.weightKg != null,
              );
              if (latest == null)
                return const _EmptyCard(
                  message: 'No body weight records yet. Add dated measurements to see changes over time.',
                );
              return Card(
                child: ListTile(
                  leading: const Icon(Icons.monitor_weight_outlined),
                  title: Text(
                    'Latest recorded weight · ${latest.weightKg!.toStringAsFixed(1)} kg',
                  ),
                  subtitle: Text(
                    'Entry date ${latest.localDate}. Open body progress for weight history, measurements, and private photos.',
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              Expanded(
                child: Text(
                  'Nutrition and hydration',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ),
              TextButton(
                onPressed: () => context.go('/nutrition'),
                child: const Text('Open'),
              ),
            ],
          ),
          nutrition.when(
            loading: () => const LinearProgressIndicator(),
            error: (error, _) => _ErrorCard(
              message: 'Nutrition history could not be loaded: $error',
              onRetry: () => ref.invalidate(recentNutritionDaysProvider),
            ),
            data: (days) {
              final recent = days
                  .where(
                    (day) =>
                        day.localDate.compareTo(weekStart) >= 0 &&
                        day.localDate.compareTo(today) <= 0,
                  )
                  .toList();
              final withMeals = recent
                  .where((day) => day.meals.isNotEmpty)
                  .toList();
              final withWater = recent.where((day) => day.waterMl > 0).toList();
              if (recent.isEmpty)
                return const _EmptyCard(
                  message: 'No nutrition or hydration records yet. Days without logs are not counted as zero intake.',
                );
              final averageCalories = withMeals.isEmpty
                  ? null
                  : withMeals.fold<double>(
                          0,
                          (sum, day) => sum + day.calories,
                        ) /
                        withMeals.length;
              final averageProtein = withMeals.isEmpty
                  ? null
                  : withMeals.fold<double>(
                          0,
                          (sum, day) => sum + day.proteinG,
                        ) /
                        withMeals.length;
              final averageWater = withWater.isEmpty
                  ? null
                  : withWater.fold<int>(0, (sum, day) => sum + day.waterMl) /
                        withWater.length;
              return Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${withMeals.length} logged meal days · ${withWater.length} logged water days in the past 7 days',
                      ),
                      if (averageCalories != null)
                        Text(
                          'Recorded daily average: ${averageCalories.round()} kcal · ${averageProtein!.round()} g protein',
                        ),
                      if (averageWater != null)
                        Text(
                          'Water average on logged days: ${averageWater.round()} ml',
                        ),
                      const SizedBox(height: 6),
                      const Text(
                        'Only dates with saved records contribute to these averages.',
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              Expanded(
                child: Text(
                  'Personal habits',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ),
              TextButton(
                onPressed: () => context.go('/habits'),
                child: const Text('Open'),
              ),
            ],
          ),
          if (habitLogs == null)
            const _EmptyCard(message: 'Sign in to view habit check-ins.')
          else
            habitLogs.when(
              loading: () => const LinearProgressIndicator(),
              error: (error, _) => _ErrorCard(
                message: 'Habit history could not be loaded: $error',
                onRetry: () => ref.invalidate(habitCheckInsProvider(habits!)),
              ),
              data: (items) {
                final count = items
                    .where(
                      (item) =>
                          item.localDate.compareTo(weekStart) >= 0 &&
                          item.localDate.compareTo(today) <= 0,
                    )
                    .length;
                return count == 0
                    ? const _EmptyCard(
                        message: 'No habit check-ins in the past 7 days.',
                      )
                    : Card(
                        child: ListTile(
                          leading: const Icon(Icons.check_circle_outline),
                          title: Text('$count check-ins in the past 7 days'),
                          subtitle: const Text(
                            'Each check-in comes from a personal goal you created.',
                          ),
                        ),
                      );
              },
            ),
        ],
      ),
    );
  }
}

extension _FirstWhereOrNull<T> on List<T> {
  T? firstOrNullWhere(bool Function(T) test) {
    for (final item in this) {
      if (test(item)) return item;
    }
    return null;
  }
}

class _Milestone extends StatelessWidget {
  const _Milestone({required this.label, required this.earned});
  final String label;
  final bool earned;
  @override
  Widget build(BuildContext context) => Chip(
    avatar: Icon(
      earned ? Icons.verified_outlined : Icons.lock_outline,
      size: 18,
    ),
    label: Text(label),
  );
}

class _EmptyCard extends StatelessWidget {
  const _EmptyCard({required this.message, this.action, this.actionLabel});
  final String message;
  final VoidCallback? action;
  final String? actionLabel;
  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(message),
          if (action != null)
            TextButton(onPressed: action, child: Text(actionLabel ?? 'Open')),
        ],
      ),
    ),
  );
}

class _ErrorCard extends StatelessWidget {
  const _ErrorCard({required this.message, required this.onRetry});
  final String message;
  final VoidCallback onRetry;
  @override
  Widget build(BuildContext context) => Card(
    child: ListTile(
      title: Text(message),
      trailing: IconButton(
        tooltip: 'Retry',
        onPressed: onRetry,
        icon: const Icon(Icons.refresh),
      ),
    ),
  );
}
