import 'package:flutter/material.dart';
import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest.dart' as timezone_data;
import 'package:timezone/timezone.dart' as timezone;

import 'core/theme/app_theme.dart';
import 'features/notifications/local_reminder_service.dart';

Future<void> initializeAppServices() async {
  timezone_data.initializeTimeZones();
  try {
    final local = await FlutterTimezone.getLocalTimezone();
    timezone.setLocalLocation(timezone.getLocation(local.identifier));
  } catch (_) {
    // If the OS does not report an IANA identifier, preserve the package UTC default.
  }
  try {
    await LocalReminderService.instance.initialize();
  } catch (_) {
    /* optional device capability; settings reports permission/setup failures */
  }
  await FirebaseAnalytics.instance.setAnalyticsCollectionEnabled(false);
}

class BootstrapFailureApp extends StatelessWidget {
  const BootstrapFailureApp({required this.message, super.key});
  final String message;

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'FitForge AI setup',
    theme: AppTheme.dark,
    home: Scaffold(
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.fitness_center, size: 48),
                const SizedBox(height: 20),
                Text(
                  'Configuration needed',
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                const SizedBox(height: 12),
                Text(message, textAlign: TextAlign.center),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}
