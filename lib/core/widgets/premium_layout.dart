import 'dart:ui' show FontFeature;

import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

abstract final class AppLayout {
  static const compact = 680.0;
  static const wide = 1080.0;
  static const contentMax = 1280.0;
  static double gutter(BuildContext context) =>
      MediaQuery.sizeOf(context).width < compact ? 20 : 36;
  static EdgeInsets pagePadding(BuildContext context) =>
      EdgeInsets.fromLTRB(gutter(context), 12, gutter(context), 32);
}

class BrandMark extends StatelessWidget {
  const BrandMark({super.key, this.inverse = false, this.compact = false});
  final bool inverse;
  final bool compact;
  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: inverse ? Colors.white.withValues(alpha: .12) : AppTheme.night,
          borderRadius: BorderRadius.circular(12),
        ),
        child: const Icon(
          Icons.stacked_line_chart_rounded,
          color: Color(0xFF00F0C8),
          size: 23,
        ),
      ),
      if (!compact) ...[
        const SizedBox(width: 11),
        Text(
          'fitforge',
          style: Theme.of(context).textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.w800,
            letterSpacing: -1,
            color: inverse ? Colors.white : null,
          ),
        ),
        const SizedBox(width: 5),
        Text(
          ' / AI',
          style: Theme.of(context).textTheme.labelSmall?.copyWith(
            color: inverse
                ? const Color(0xFF00F0C8)
                : Theme.of(context).colorScheme.primary,
          ),
        ),
      ],
    ],
  );
}

class Eyebrow extends StatelessWidget {
  const Eyebrow(this.text, {super.key, this.color});
  final String text;
  final Color? color;
  @override
  Widget build(BuildContext context) => Text(
    text.toUpperCase(),
    style: Theme.of(context).textTheme.labelSmall
        ?.copyWith(color: color ?? Theme.of(context).colorScheme.primary),
  );
}

class AppPage extends StatelessWidget {
  const AppPage({
    super.key,
    this.appBar,
    required this.body,
    this.floatingActionButton,
    this.bottomNavigationBar,
    this.resizeToAvoidBottomInset,
  });
  final AppBar? appBar;
  final Widget body;
  final Widget? floatingActionButton;
  final Widget? bottomNavigationBar;
  final bool? resizeToAvoidBottomInset;
  @override
  Widget build(BuildContext context) {
    final title = appBar?.title;
    final titleText = title is Text ? title.data ?? '' : '';
    final (section, subtitle, icon) = switch (titleText) {
      'Training plan' => (
        'YOUR PROGRAM',
        'Build a program around your goals and availability.',
        Icons.calendar_month_outlined,
      ),
      'Train' => (
        'THE TRAINING FLOOR',
        'Start a session, log your sets and track rest.',
        Icons.fitness_center_outlined,
      ),
      'Progress' => (
        'THE BIG PICTURE',
        'Your training, cardio and nutrition over time.',
        Icons.insights_outlined,
      ),
      'Nutrition' => (
        'FUEL & RECOVER',
        'Log meals, track water and review your daily totals.',
        Icons.restaurant_outlined,
      ),
      'Cardio' => (
        'GO THE DISTANCE',
        'Record an activity manually or track it with GPS.',
        Icons.directions_run_outlined,
      ),
      'Body progress' => (
        'YOUR EVOLUTION',
        'Track measurements and compare private progress photos.',
        Icons.monitor_weight_outlined,
      ),
      'AI coach' => (
        'IN YOUR CORNER',
        'Ask about training, recovery and building a routine.',
        Icons.auto_awesome_outlined,
      ),
      'Settings' => (
        'MAKE IT YOURS',
        'Manage your profile, preferences and permissions.',
        Icons.tune_outlined,
      ),
      'Habits' => (
        'EVERYDAY MOMENTUM',
        'Set daily habits and track your check-ins.',
        Icons.check_circle_outline,
      ),
      'Health data' => (
        'CONNECTED WELLBEING',
        'Connect steps, workouts and heart-rate data.',
        Icons.favorite_border,
      ),
      'Insights and weekly reviews' => (
        'REFLECT & REFINE',
        'Review your week and choose what to work on next.',
        Icons.auto_graph_outlined,
      ),
      'Exercise library' => (
        'THE MOVEMENT LIBRARY',
        'Find exercises by muscle, equipment and experience.',
        Icons.grid_view_outlined,
      ),
      'Saved routines' => (
        'YOUR PLAYBOOK',
        'Save a session structure to use again.',
        Icons.bookmarks_outlined,
      ),
      'Your training profile' => (
        'BUILT AROUND YOU',
        'Personalize your goals, schedule and training setup.',
        Icons.person_outline,
      ),
      'Privacy and health information' => (
        'YOUR INFORMATION',
        'Understand how your information is used and stored.',
        Icons.privacy_tip_outlined,
      ),
      _ => (
        'FITFORGE / WORKSPACE',
        'Intentional training. Everyday progress.',
        Icons.spa_outlined,
      ),
    };
    return Scaffold(
      resizeToAvoidBottomInset: resizeToAvoidBottomInset,
      floatingActionButton: floatingActionButton,
      bottomNavigationBar: bottomNavigationBar,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: AppLayout.contentMax),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (appBar != null)
                  Padding(
                    padding: EdgeInsets.fromLTRB(
                      AppLayout.gutter(context),
                      18,
                      AppLayout.gutter(context),
                      18,
                    ),
                    child: LayoutBuilder(
                      builder: (context, box) {
                        final theme = Theme.of(context);
                        final compact = box.maxWidth < AppLayout.compact;
                        final actions = appBar?.actions;
                        final heading = Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Eyebrow(section),
                            const SizedBox(height: 10),
                            DefaultTextStyle(
                              style: (compact
                                  ? theme.textTheme.headlineMedium
                                  : theme.textTheme.headlineLarge)!,
                              child: title ?? const SizedBox.shrink(),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              subtitle,
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        );
                        final controls = actions == null
                            ? null
                            : Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: actions,
                              );
                        final back =
                            appBar?.leading ??
                            ((ModalRoute.of(context)?.canPop ?? false)
                                ? const BackButton()
                                : null);
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (back != null)
                              Padding(
                                padding: const EdgeInsets.only(bottom: 8),
                                child: back,
                              ),
                            if (compact) ...[
                              heading,
                              if (controls != null) ...[
                                const SizedBox(height: 16),
                                controls,
                              ],
                            ] else
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.center,
                                children: [
                                  Expanded(child: heading),
                                  const SizedBox(width: 24),
                                  if (controls != null)
                                    ConstrainedBox(
                                      constraints: BoxConstraints(
                                        maxWidth: box.maxWidth * .35,
                                      ),
                                      child: controls,
                                    )
                                  else
                                    Icon(
                                      icon,
                                      color: theme.colorScheme.secondary,
                                    ),
                                ],
                              ),
                            const SizedBox(height: 18),
                            Divider(
                              height: 1,
                              color: theme.colorScheme.outlineVariant,
                            ),
                          ],
                        );
                      },
                    ),
                  ),
                Expanded(child: body),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class AdaptivePanels extends StatelessWidget {
  const AdaptivePanels({
    super.key,
    required this.children,
    this.minWidth = 260,
    this.gap = 16,
  });
  final List<Widget> children;
  final double minWidth;
  final double gap;
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      if (children.isEmpty) return const SizedBox.shrink();
      final columns = ((box.maxWidth + gap) / (minWidth + gap)).floor().clamp(
        1,
        children.length,
      );
      final width = (box.maxWidth - gap * (columns - 1)) / columns;
      return Wrap(
        spacing: gap,
        runSpacing: gap,
        children: [
          for (final child in children) SizedBox(width: width, child: child),
        ],
      );
    },
  );
}

class FeatureTile extends StatelessWidget {
  const FeatureTile({
    super.key,
    required this.icon,
    required this.title,
    required this.description,
    required this.onTap,
    this.number,
  });
  final IconData icon;
  final String title;
  final String description;
  final VoidCallback onTap;
  final String? number;
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(9),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.primaryContainer,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(
                      icon,
                      size: 21,
                      color: theme.colorScheme.secondary,
                    ),
                  ),
                  const Spacer(),
                  Icon(
                    Icons.north_east_rounded,
                    size: 17,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Text(title, style: theme.textTheme.titleMedium),
              const SizedBox(height: 5),
              Text(description, style: theme.textTheme.bodySmall),
            ],
          ),
        ),
      ),
    );
  }
}

class MetricTile extends StatelessWidget {
  const MetricTile({
    super.key,
    required this.label,
    required this.value,
    this.unit,
    this.note,
    this.highlight = false,
  });

  final String label;
  final String value;
  final String? unit;
  final String? note;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: highlight
            ? theme.colorScheme.primaryContainer
            : theme.colorScheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: theme.colorScheme.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: theme.textTheme.labelMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            value,
            style: theme.textTheme.headlineLarge?.copyWith(
              fontFeatures: const [FontFeature.tabularFigures()],
              color: highlight ? theme.colorScheme.secondary : null,
            ),
          ),
          if (unit != null) ...[
            const SizedBox(height: 2),
            Text(
              unit!,
              style: theme.textTheme.labelMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
          if (note != null) ...[
            const SizedBox(height: 12),
            Text(note!, style: theme.textTheme.bodySmall),
          ],
        ],
      ),
    );
  }
}
