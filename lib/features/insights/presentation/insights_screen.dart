import '../../../core/widgets/premium_layout.dart';

import 'package:cloud_functions/cloud_functions.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../auth/presentation/auth_providers.dart';
import 'insights_providers.dart';

class InsightsScreen extends ConsumerStatefulWidget {
  const InsightsScreen({super.key});
  @override
  ConsumerState<InsightsScreen> createState() => _InsightsScreenState();
}

class _InsightsScreenState extends ConsumerState<InsightsScreen> {
  bool _requesting = false;
  String? _message;

  Future<void> _request(String uid) async {
    setState(() {
      _requesting = true;
      _message = null;
    });
    try {
      await FirebaseFunctions.instanceFor(region: 'us-central1')
          .httpsCallable('requestWeeklyReview')
          .call();
      ref.invalidate(weeklyReviewsProvider(uid));
      if (mounted)
        setState(
          () => _message = 'Your review request is queued. It will appear after the server finishes processing your saved logs.',
        );
    } on FirebaseFunctionsException catch (error) {
      if (mounted)
        setState(
          () => _message =
              'The review could not be queued: ${error.message ?? error.code}',
        );
    } catch (error) {
      if (mounted)
        setState(() => _message = 'The review could not be queued: $error');
    } finally {
      if (mounted) setState(() => _requesting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final uid = ref.watch(authStateProvider).value?.uid;
    if (uid == null)
      return const AppPage(
        body: Center(child: Text('Sign in to view your insights.')),
      );
    final reviews = ref.watch(weeklyReviewsProvider(uid));
    return AppPage(
      appBar: AppBar(title: const Text('Insights and weekly reviews')),
      body: ListView(
        padding: AppLayout.pagePadding(context),
        children: [
          Text(
            'Reviews use the training, cardio, and habit records you saved for their date range. No activity outside FitForge is inferred.',
            style: Theme.of(context).textTheme.bodyLarge,
          ),
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: _requesting ? null : () => _request(uid),
            icon: const Icon(Icons.refresh),
            label: Text(
              _requesting ? 'Queuing…' : 'Generate this week’s review',
            ),
          ),
          if (_message != null)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: Text(_message!),
            ),
          const SizedBox(height: 12),
          reviews.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (error, _) => Card(
              child: ListTile(
                title: Text('Reviews could not be loaded: $error'),
                trailing: IconButton(
                  tooltip: 'Retry',
                  onPressed: () => ref.invalidate(weeklyReviewsProvider(uid)),
                  icon: const Icon(Icons.refresh),
                ),
              ),
            ),
            data: (items) {
              if (items.isEmpty)
                return const Card(
                  child: Padding(
                    padding: EdgeInsets.all(18),
                    child: Text(
                      'No weekly reviews yet. Request one now or enable Sunday reviews in Settings.',
                    ),
                  ),
                );
              return Column(
                children: [
                  for (final review in items)
                    Card(
                      child: ExpansionTile(
                        title: Text('${review.weekStart} to ${review.weekEnd}'),
                        subtitle: Text(
                          review.pending
                              ? 'Waiting to sync'
                              : 'Weekly review · saved logs only',
                        ),
                        childrenPadding: const EdgeInsets.fromLTRB(
                          16,
                          0,
                          16,
                          16,
                        ),
                        children: [
                          for (final win in review.wins)
                            ListTile(
                              leading: const Icon(Icons.emoji_events_outlined),
                              title: Text(win),
                            ),
                          if (review.concerns.isNotEmpty)
                            for (final concern in review.concerns)
                              ListTile(
                                leading: const Icon(Icons.info_outline),
                                title: Text(concern),
                              ),
                          ListTile(
                            leading: const Icon(Icons.flag_outlined),
                            title: const Text('Next-week focus'),
                            subtitle: Text(review.nextWeekFocus),
                          ),
                          for (
                            var index = 0;
                            index < review.tips.length;
                            index++
                          )
                            ListTile(
                              leading: CircleAvatar(
                                child: Text('${index + 1}'),
                              ),
                              title: Text(review.tips[index]),
                            ),
                          if (review.stats.isNotEmpty)
                            Text(
                              'Strength ${review.stats['strengthWorkouts'] ?? 0} sessions · Cardio ${review.stats['cardioActivities'] ?? 0} sessions · ${review.stats['habitCheckIns'] ?? 0} habit check-ins',
                            ),
                        ],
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
