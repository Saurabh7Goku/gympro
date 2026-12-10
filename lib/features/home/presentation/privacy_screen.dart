import '../../../core/widgets/premium_layout.dart';

import 'package:flutter/material.dart';

class PrivacyScreen extends StatelessWidget {
  const PrivacyScreen({super.key});
  @override
  Widget build(BuildContext context) => AppPage(
    appBar: AppBar(title: const Text('Privacy and health information')),
    body: ListView(
      padding: AppLayout.pagePadding(context),
      children: const [
        Text(
          'FitForge AI stores account records in Firebase for syncing between your devices. Your profile, workout logs, measurements, nutrition records, and plan history belong to your signed-in account.',
        ),
        SizedBox(height: 16),
        Text('AI coaching'),
        Text(
          'When AI processing consent is enabled and you request a plan, coaching answer, or nutrition estimate, FitForge sends relevant profile fields, permitted exercise catalogue details, a bounded recent coach conversation, or the meal description/photo needed for that request to Firebase AI Logic. Review generated estimates and plan proposals before saving them.',
        ),
        SizedBox(height: 16),
        Text('Health and readiness'),
        Text(
          'Calculations are estimates and do not diagnose, treat, or provide medical clearance. A positive readiness response restricts prescriptive plans; the disclaimer acknowledgment does not override that restriction. Seek qualified medical guidance for symptoms, injury, or a readiness concern.',
        ),
        SizedBox(height: 16),
        Text('Photos and location'),
        Text(
          'Progress photos and route data are private and require a direct user action. If you choose a meal-photo estimate, the image bytes are sent to Firebase AI Logic for that request; this flow does not upload the image to FitForge Storage. Health samples are read on demand from Apple Health or Google Health Connect and are not copied to your FitForge account. Device health and location access are optional and can be denied.',
        ),
        SizedBox(height: 16),
        Text('Data rights'),
        Text(
          'Account export creates a ZIP of your profile, Firestore records, and private media files. Account deletion is queued for retryable server processing; signing out of the pending screen does not cancel the request.',
        ),
      ],
    ),
  );
}
