import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/widgets/premium_layout.dart';

class AppShell extends StatelessWidget {
  const AppShell({required this.child, super.key});
  final Widget child;
  static const destinations = [
    ('/home', 'Overview', Icons.space_dashboard_outlined),
    ('/plan', 'Training plan', Icons.calendar_month_outlined),
    ('/train', 'Train', Icons.fitness_center_outlined),
    ('/progress', 'Progress', Icons.insights_outlined),
    ('/settings', 'Settings', Icons.tune_outlined),
  ];
  static const extras = [
    ('/nutrition', 'Nutrition', Icons.restaurant_outlined),
    ('/cardio', 'Cardio', Icons.directions_run_outlined),
    ('/body', 'Body progress', Icons.monitor_weight_outlined),
    ('/habits', 'Habits', Icons.check_circle_outline),
    ('/coach', 'AI coach', Icons.auto_awesome_outlined),
    ('/exercises', 'Exercises', Icons.grid_view_outlined),
    ('/routines', 'Routines', Icons.bookmarks_outlined),
    ('/insights', 'Weekly insights', Icons.auto_graph_outlined),
    ('/health', 'Health data', Icons.favorite_border),
  ];
  @override
  Widget build(BuildContext context) {
    final location = GoRouterState.of(context).uri.path;
    final selected = switch (location) {
      '/plan' => 1,
      '/train' || '/exercises' || '/routines' || '/cardio' || '/health' => 2,
      '/progress' || '/body' || '/nutrition' || '/habits' || '/insights' => 3,
      '/settings' => 4,
      _ => 0,
    };
    return LayoutBuilder(
      builder: (context, box) {
        final desktop = box.maxWidth >= AppLayout.wide;
        final tablet = box.maxWidth >= AppLayout.compact;
        return Scaffold(
          body: Row(
            children: [
              if (desktop)
                Container(
                  width: (box.maxWidth * .19).clamp(220, 276),
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.surfaceContainer,
                    border: Border(
                      right: BorderSide(
                        color: Theme.of(context).colorScheme.outlineVariant,
                      ),
                    ),
                  ),
                  child: SafeArea(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Padding(
                          padding: EdgeInsets.fromLTRB(24, 30, 24, 36),
                          child: BrandMark(),
                        ),
                        Expanded(
                          child: ListView(
                            padding: const EdgeInsets.symmetric(horizontal: 14),
                            children: [
                              const Padding(
                                padding: EdgeInsets.fromLTRB(14, 0, 0, 14),
                                child: Eyebrow('YOUR WORKSPACE'),
                              ),
                              for (final destination in destinations.take(4))
                                _NavItem(
                                  destination: destination,
                                  selected: location == destination.$1,
                                ),
                              const Padding(
                                padding: EdgeInsets.fromLTRB(14, 28, 0, 12),
                                child: Eyebrow('LIFE IN BALANCE'),
                              ),
                              for (final destination in extras)
                                _NavItem(
                                  destination: destination,
                                  selected: location == destination.$1,
                                ),
                            ],
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.all(14),
                          child: Column(
                            children: [
                              const Divider(height: 1),
                              const SizedBox(height: 12),
                              _NavItem(
                                destination: destinations.last,
                                selected: location == '/settings',
                              ),
                              const SizedBox(height: 12),
                              Text(
                                'A little better, every day.',
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                )
              else if (tablet)
                SafeArea(
                  child: NavigationRail(
                    selectedIndex: selected,
                    labelType: NavigationRailLabelType.all,
                    backgroundColor: Theme.of(context)
                        .colorScheme
                        .surfaceContainer,
                    leading: const Padding(
                      padding: EdgeInsets.symmetric(vertical: 20),
                      child: BrandMark(compact: true),
                    ),
                    destinations: [
                      for (final d in destinations)
                        NavigationRailDestination(
                          icon: Icon(d.$3),
                          label: Text(d.$2),
                        ),
                    ],
                    onDestinationSelected: (i) =>
                        context.go(destinations[i].$1),
                  ),
                ),
              Expanded(child: child),
            ],
          ),
          bottomNavigationBar: tablet
              ? null
              : DecoratedBox(
                  decoration: BoxDecoration(
                    border: Border(
                      top: BorderSide(
                        color: Theme.of(context).colorScheme.outlineVariant,
                      ),
                    ),
                  ),
                  child: NavigationBar(
                    selectedIndex: selected,
                    destinations: [
                      for (var i = 0; i < destinations.length; i++)
                        NavigationDestination(
                          icon: Icon(destinations[i].$3),
                          label: const [
                            'Home',
                            'Plan',
                            'Train',
                            'Progress',
                            'Settings',
                          ][i],
                        ),
                    ],
                    onDestinationSelected: (i) =>
                        context.go(destinations[i].$1),
                  ),
                ),
        );
      },
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({required this.destination, required this.selected});
  final (String, String, IconData) destination;
  final bool selected;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 3),
    child: Material(
      color: selected
          ? Theme.of(context).colorScheme.secondaryContainer
          : Colors.transparent,
      borderRadius: BorderRadius.circular(10),
      child: ListTile(
        dense: true,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 1),
        leading: Icon(destination.$3, size: 20),
        title: Text(
          destination.$2,
          style: Theme.of(context).textTheme.labelLarge?.copyWith(
            fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
          ),
        ),
        trailing: selected
            ? Icon(
                Icons.circle,
                size: 5,
                color: Theme.of(context).colorScheme.secondary,
              )
            : null,
        onTap: () => context.go(destination.$1),
      ),
    ),
  );
}
