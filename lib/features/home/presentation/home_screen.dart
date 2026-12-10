import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:collection/collection.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../core/widgets/async_value_view.dart';
import '../../../core/widgets/premium_layout.dart';
import '../../../core/time/training_date.dart';
import '../../plans/domain/training_plan_calendar.dart';
import '../../plans/presentation/plan_providers.dart';
import '../../profile/presentation/profile_providers.dart';
import '../../workouts/presentation/workout_providers.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(currentProfileProvider);
    final workouts = ref.watch(recentWorkoutsProvider);
    final plans = ref.watch(currentPlansProvider);
    final activePlan = plans.value
        ?.where((item) => item.status == 'accepted')
        .firstOrNull;
    final date = activePlan == null
        ? DateTime.now().toLocal()
        : TrainingDate.todayIn(activePlan.payload['timezoneId'] as String?);
    final today = activePlan == null
        ? null
        : TrainingPlanCalendar.dayFor(activePlan.payload, date);
    final name = profile.value?.displayName;
    final gentle = profile.value?.readinessFlag == true;
    final rest = today?['type'] == 'rest';
    final hour = DateTime.now().hour;
    final greeting = hour < 12
        ? 'morning'
        : hour < 17
        ? 'afternoon'
        : 'evening';
    final theme = Theme.of(context);
    return AppPage(
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(currentProfileProvider);
          ref.invalidate(recentWorkoutsProvider);
          ref.invalidate(currentPlansProvider);
        },
        child: ListView(
          padding: AppLayout.pagePadding(context),
          physics: const AlwaysScrollableScrollPhysics(),
          children: [
            const SizedBox(height: 20),
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 18,
              runSpacing: 18,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Eyebrow(DateFormat('EEEE, d MMMM').format(date)),
                    const SizedBox(height: 12),
                    Text(
                      'Good $greeting${name?.isNotEmpty == true ? ', ${name!.split(' ').first}' : ''}.',
                      style: theme.textTheme.headlineMedium,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Your training at a glance.',
                      style: theme.textTheme.bodyLarge?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
                OutlinedButton.icon(
                  onPressed: () => context.go('/coach'),
                  icon: const Icon(Icons.auto_awesome_outlined, size: 18),
                  label: const Text('Talk to your coach'),
                ),
              ],
            ),
            const SizedBox(height: 30),
            LayoutBuilder(
              builder: (context, box) {
                final hero = Container(
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [Color(0xFF551888), Color(0xFF241135)],
                    ),
                    borderRadius: BorderRadius.circular(18),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: Stack(
                    children: [
                      Positioned.fill(
                        child: CustomPaint(painter: _OrbitPainter()),
                      ),
                      Padding(
                        padding: EdgeInsets.all(box.maxWidth < 500 ? 24 : 32),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Row(
                              children: [
                                Icon(
                                  Icons.circle,
                                  size: 6,
                                  color: Color(0xFF00F0C8),
                                ),
                                SizedBox(width: 9),
                                Eyebrow(
                                  'YOUR FOCUS / TODAY',
                                  color: Color(0xFF00F0C8),
                                ),
                              ],
                            ),
                            const SizedBox(height: 24),
                            ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 500),
                              child: Text(
                                gentle
                                    ? 'Make room for recovery.'
                                    : rest
                                    ? 'Rest is part of the work.'
                                    : today?['focus'] as String? ?? 'Your next chapter\nstarts with a plan.',
                                style: theme.textTheme.headlineLarge?.copyWith(
                                  color: const Color(0xFFF7F2FF),
                                ),
                              ),
                            ),
                            const SizedBox(height: 16),
                            ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 440),
                              child: Text(
                                gentle
                                    ? 'Keep activity gentle. Your readiness answers restrict prescribed training; you can still log your movement.'
                                    : today == null
                                    ? 'Give your week a little structure. Explore your training plan or begin with a freestyle session.'
                                    : rest
                                    ? 'Take a breath, recover well, and come back ready for your next session.'
                                    : '${today['estimatedMinutes'] ?? 0} minutes · ${today['type'] ?? 'training'}\n${today['rationale'] ?? 'Train with intention, one set at a time.'}',
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  color: const Color(0xFFC6B8DA),
                                ),
                              ),
                            ),
                            const SizedBox(height: 28),
                            FilledButton.icon(
                              style: FilledButton.styleFrom(
                                backgroundColor: const Color(0xFFB026FF),
                                foregroundColor: Colors.white,
                              ),
                              onPressed: () =>
                                  context.go(gentle ? '/train' : '/plan'),
                              iconAlignment: IconAlignment.end,
                              icon: const Icon(Icons.arrow_forward, size: 18),
                              label: Text(
                                gentle
                                    ? 'Log gentle activity'
                                    : today == null
                                    ? 'Explore your training plan'
                                    : rest
                                    ? 'View recovery plan'
                                    : 'Review today’s workout',
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                );
                final recent = workouts.value ?? const [];
                final weekCount = recent
                    .where(
                      (entry) =>
                          entry.startedAt != null &&
                          DateTime.now()
                                  .difference(entry.startedAt!.toLocal())
                                  .inDays <
                              7,
                    )
                    .length;
                final intention = Card(
                  child: Padding(
                    padding: const EdgeInsets.all(22),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(
                              Icons.insights_rounded,
                              color: theme.colorScheme.secondary,
                            ),
                            const SizedBox(width: 10),
                            Text(
                              'Your week',
                              style: theme.textTheme.titleMedium,
                            ),
                            const Spacer(),
                            const Eyebrow('LAST 7 DAYS'),
                          ],
                        ),
                        const SizedBox(height: 24),
                        AdaptivePanels(
                          minWidth: 110,
                          gap: 16,
                          children: [
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '$weekCount',
                                  style: theme.textTheme.displaySmall?.copyWith(
                                    color: theme.colorScheme.secondary,
                                  ),
                                ),
                                Text(
                                  'sessions completed',
                                  style: theme.textTheme.bodySmall,
                                ),
                              ],
                            ),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '${profile.value?.trainingDays ?? 0}',
                                  style: theme.textTheme.displaySmall,
                                ),
                                Text(
                                  'days planned per week',
                                  style: theme.textTheme.bodySmall,
                                ),
                              ],
                            ),
                          ],
                        ),
                        const SizedBox(height: 20),
                        TextButton.icon(
                          onPressed: () => context.go('/progress'),
                          icon: const Icon(
                            Icons.arrow_forward_rounded,
                            size: 18,
                          ),
                          label: const Text('View your progress'),
                        ),
                      ],
                    ),
                  ),
                );
                return box.maxWidth >= 900
                    ? Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(flex: 7, child: hero),
                          const SizedBox(width: 20),
                          Expanded(flex: 4, child: intention),
                        ],
                      )
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [hero, const SizedBox(height: 14), intention],
                      );
              },
            ),
            const SizedBox(height: 28),
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Training tools',
                    style: theme.textTheme.titleLarge,
                  ),
                ),
                const Eyebrow('QUICK ACCESS'),
              ],
            ),
            const SizedBox(height: 12),
            AdaptivePanels(
              minWidth: 145,
              children: [
                FeatureTile(
                  icon: Icons.fitness_center_outlined,
                  title: 'Training',
                  description: 'Your next session starts here.',
                  onTap: () => context.go('/train'),
                ),
                FeatureTile(
                  icon: Icons.restaurant_outlined,
                  title: 'Nutrition',
                  description: 'Fuel the way you want to feel.',
                  onTap: () => context.go('/nutrition'),
                ),
                FeatureTile(
                  icon: Icons.directions_run_outlined,
                  title: 'Cardio',
                  description: 'Get outside. Find your pace.',
                  onTap: () => context.go('/cardio'),
                ),
                FeatureTile(
                  icon: Icons.monitor_weight_outlined,
                  title: 'Body progress',
                  description: 'See how far you’ve come.',
                  onTap: () => context.go('/body'),
                ),
              ],
            ),
            const SizedBox(height: 30),
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Recent activity',
                    style: theme.textTheme.titleLarge,
                  ),
                ),
                TextButton(
                  onPressed: () => context.go('/progress'),
                  child: const Text('View progress'),
                ),
              ],
            ),
            AsyncValueView(
              value: workouts,
              retry: () => ref.invalidate(recentWorkoutsProvider),
              data: (items) {
                if (items.isEmpty)
                  return Card(
                    child: Padding(
                      padding: const EdgeInsets.all(26),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(
                            Icons.timeline_outlined,
                            color: theme.colorScheme.secondary,
                          ),
                          const SizedBox(height: 16),
                          Text(
                            'Your story is still unfolding.',
                            style: theme.textTheme.titleMedium,
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Finish your first session and your training history will begin here.',
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                          const SizedBox(height: 12),
                          TextButton.icon(
                            onPressed: () => context.go('/train'),
                            iconAlignment: IconAlignment.end,
                            icon: const Icon(Icons.arrow_forward, size: 16),
                            label: const Text('Start a freestyle session'),
                          ),
                        ],
                      ),
                    ),
                  );
                return Card(
                  child: Column(
                    children: [
                      for (final item in items.take(4))
                        ListTile(
                          leading: Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: theme.colorScheme.secondaryContainer,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: const Icon(
                              Icons.fitness_center_outlined,
                              size: 20,
                            ),
                          ),
                          title: Text(
                            (item.payload['mode'] as String? ?? 'Workout')
                                .replaceAll('_', ' '),
                          ),
                          subtitle: Text(
                            item.startedAt == null
                                ? 'Date unavailable'
                                : DateFormat('d MMM · h:mm a')
                                      .format(item.startedAt!.toLocal()),
                          ),
                          trailing: item.hasPendingWrites
                              ? const Icon(
                                  Icons.sync,
                                  semanticLabel: 'Waiting to sync',
                                )
                              : const Icon(
                                  Icons.check_circle_outline,
                                  size: 20,
                                ),
                        ),
                    ],
                  ),
                );
              },
            ),
            const SizedBox(height: 24),
            Center(
              child: Text(
                'FITFORGE / YOUR TRAINING HUB',
                style: theme.textTheme.labelSmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _OrbitPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = const Color(0xFF9D42E0).withValues(alpha: .35);
    final center = Offset(size.width * 1.06, size.height * .4);
    for (var i = 0; i < 5; i++) {
      canvas.drawCircle(center, size.shortestSide * (.32 + i * .13), paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
