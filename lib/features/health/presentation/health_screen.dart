import '../../../core/widgets/premium_layout.dart';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../profile/presentation/profile_providers.dart';
import '../data/health_repository.dart';
import 'health_providers.dart';

class HealthScreen extends ConsumerStatefulWidget {
  const HealthScreen({super.key});

  @override
  ConsumerState<HealthScreen> createState() => _HealthScreenState();
}

class _HealthScreenState extends ConsumerState<HealthScreen> {
  HealthWeekSummary? _summary;
  bool _loading = false;
  String? _error;

  Future<void> _connectAndRead() async {
    if (ref.read(currentProfileProvider).value?.healthDataConsent != true) {
      setState(
        () => _error = 'Enable Health data access in Settings before connecting a device health app.',
      );
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final summary = await ref
          .read(healthRepositoryProvider)
          .readLastSevenDays();
      if (mounted) setState(() => _summary = summary);
    } catch (error) {
      if (mounted) setState(() => _error = _messageFor(error));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  String _messageFor(Object error) {
    if (error is UnsupportedError)
      return error.message ?? 'Health data is unavailable on this platform.';
    if (error is StateError) return error.message.toString();
    return 'Could not read health data. Check the device health app and permissions, then try again.';
  }

  @override
  Widget build(BuildContext context) {
    final profile = ref.watch(currentProfileProvider).value;
    final consent = profile?.healthDataConsent == true;
    return AppPage(
      appBar: AppBar(title: const Text('Health data')),
      body: ListView(
        padding: AppLayout.pagePadding(context),
        children: [
          Text(
            'Your activity, from your device',
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          const SizedBox(height: 8),
          const Text(
            'Read the last seven days of steps, saved workouts, and timestamped heart-rate samples from Apple Health or Google Health Connect. These samples stay on this device and are not copied to your FitForge account.',
          ),
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Icon(
                        consent
                            ? Icons.verified_user_outlined
                            : Icons.lock_outline,
                        color: Theme.of(context).colorScheme.primary,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          consent
                              ? 'Health access is enabled in FitForge.'
                              : 'Health access is off in FitForge.',
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  FilledButton.icon(
                    onPressed: _loading || !consent ? null : _connectAndRead,
                    icon: _loading
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.sync),
                    label: Text(
                      _loading ? 'Reading device data…' : 'Connect or refresh',
                    ),
                  ),
                  if (!consent)
                    const Padding(
                      padding: EdgeInsets.only(top: 8),
                      child: Text(
                        'Turn on Health data access in Settings first. Device permissions are requested only when you press Connect.',
                      ),
                    ),
                  if (!consent)
                    TextButton.icon(
                      onPressed: () => context.push('/settings'),
                      icon: const Icon(Icons.settings_outlined),
                      label: const Text('Open settings'),
                    ),
                ],
              ),
            ),
          ),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Text(
                _error!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ),
          if (_summary != null) ...[
            const SizedBox(height: 12),
            _metricCard(
              context,
              'Last seven days',
              '${_summary!.totalSteps.toString()} steps',
              '${_summary!.workoutCount} device workouts · ${_summary!.workoutMinutes} min recorded',
            ),
            const SizedBox(height: 12),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Daily steps',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 10),
                    ..._summary!.days.map((entry) {
                      final fraction = (entry.steps / 10000).clamp(0.0, 1.0);
                      return Padding(
                        padding: const EdgeInsets.symmetric(vertical: 5),
                        child: Row(
                          children: [
                            SizedBox(
                              width: 44,
                              child: Text(DateFormat('E').format(entry.day)),
                            ),
                            Expanded(
                              child: LinearProgressIndicator(
                                value: fraction,
                                minHeight: 8,
                                borderRadius: BorderRadius.circular(8),
                              ),
                            ),
                            SizedBox(
                              width: 72,
                              child: Text(
                                entry.steps.toString(),
                                textAlign: TextAlign.end,
                              ),
                            ),
                          ],
                        ),
                      );
                    }),
                    const SizedBox(height: 6),
                    Text(
                      'Bars use 10,000 steps as a visual reference, not a medical target.',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            _metricCard(
              context,
              'Heart-rate samples',
              _summary!.averageHeartRate == null
                  ? 'No samples available'
                  : '${_summary!.averageHeartRate!.round()} bpm average',
              _summary!.heartRateSamples == 0
                  ? 'No timestamped samples were shared for this period.'
                  : 'Range ${_summary!.minimumHeartRate!.round()}–${_summary!.maximumHeartRate!.round()} bpm · ${_summary!.heartRateSamples} samples',
            ),
            if (_summary!.exerciseMinutes != null) ...[
              const SizedBox(height: 12),
              _metricCard(
                context,
                'Apple exercise time',
                '${_summary!.exerciseMinutes!.round()} min',
                'Reported by Apple Health for the selected week.',
              ),
            ],
            const SizedBox(height: 12),
            const Text(
              'Heart-rate zones are not estimated from sparse health samples. FitForge shows measured values only.',
            ),
          ],
          const SizedBox(height: 16),
          const Text(
            'You can revoke device permission in Apple Health or Health Connect at any time. FitForge stores only the consent preference; this screen reads samples on request.',
          ),
        ],
      ),
    );
  }

  Widget _metricCard(
    BuildContext context,
    String title,
    String value,
    String detail,
  ) => MetricTile(label: title, value: value, note: detail);
}
