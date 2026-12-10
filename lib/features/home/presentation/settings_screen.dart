import '../../../core/widgets/premium_layout.dart';

import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:go_router/go_router.dart';
import 'package:share_plus/share_plus.dart';

import '../../auth/presentation/auth_providers.dart';
import '../../profile/presentation/profile_providers.dart';
import '../../profile/domain/user_profile.dart';
import '../../notifications/local_reminder_service.dart';
import '../../notifications/fcm_registration_service.dart';
import '../../settings/data/account_export_service.dart';
import '../../settings/presentation/delete_account_dialog.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(currentProfileProvider).value;
    final user = ref.watch(authStateProvider).value;
    final consents =
        ref.watch(currentConsentsProvider).value ?? const <String, dynamic>{};
    final preferences =
        ref.watch(currentPreferencesProvider).value ??
        const <String, dynamic>{};
    return AppPage(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        padding: AppLayout.pagePadding(context),
        children: [
          Card(
            child: ListTile(
              leading: const Icon(Icons.person_outline),
              title: Text(
                profile?.displayName.isNotEmpty == true
                    ? profile!.displayName
                    : user?.email ?? 'Your account',
              ),
              subtitle: Text(
                profile == null
                    ? 'Complete onboarding to personalize FitForge.'
                    : '${profile.goal.replaceAll('_', ' ')} · ${profile.units.name} units',
              ),
              onTap: () => context.go('/onboarding'),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: Column(
              children: [
                const _SettingsSection('Privacy & permissions'),
                SwitchListTile(
                  value: profile?.aiProcessingConsent ?? false,
                  onChanged: profile == null
                      ? null
                      : (value) => _updateConsent(context, ref, value),
                  title: const Text('AI processing consent'),
                  subtitle: const Text(
                    'Use your profile and training summaries for optional AI coaching and plans.',
                  ),
                  secondary: const Icon(Icons.auto_awesome_outlined),
                ),
                SwitchListTile(
                  value: profile?.locationConsent ?? false,
                  onChanged: profile == null
                      ? null
                      : (value) => _updateProfileConsent(
                          context,
                          ref,
                          (p) => p.copyWith(locationConsent: value),
                          'location',
                          value,
                        ),
                  title: const Text('Location and route storage'),
                  subtitle: const Text(
                    'Allow GPS workout routes to be stored privately in your account.',
                  ),
                  secondary: const Icon(Icons.location_on_outlined),
                ),
                SwitchListTile(
                  value: profile?.healthDataConsent ?? false,
                  onChanged: profile == null
                      ? null
                      : (value) => _updateProfileConsent(
                          context,
                          ref,
                          (p) => p.copyWith(healthDataConsent: value),
                          'health',
                          value,
                        ),
                  title: const Text('Health data access'),
                  subtitle: const Text(
                    'Connect steps, workouts and heart rate from your device.',
                  ),
                  secondary: const Icon(Icons.favorite_border),
                ),
                SwitchListTile(
                  value: consents['analytics'] == true,
                  onChanged: user == null
                      ? null
                      : (value) async {
                          try {
                            await ref
                                .read(profileRepositoryProvider)
                                .saveConsent(user.uid, 'analytics', value);
                            await FirebaseAnalytics.instance
                                .setAnalyticsCollectionEnabled(value);
                            ref.invalidate(currentConsentsProvider);
                          } catch (error) {
                            if (context.mounted)
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    'Analytics choice could not be saved: $error',
                                  ),
                                ),
                              );
                          }
                        },
                  title: const Text('Anonymous app analytics'),
                  subtitle: const Text(
                    'Share basic app events to improve reliability. Off by default.',
                  ),
                  secondary: const Icon(Icons.query_stats_outlined),
                ),
                const Divider(height: 1),
                const _SettingsSection('Training reminders'),
                SwitchListTile(
                  value: preferences['remindersEnabled'] == true,
                  onChanged: user == null || profile == null
                      ? null
                      : (value) => _setWorkoutReminder(
                          context,
                          ref,
                          user.uid,
                          profile.preferredReminderTime,
                          value,
                        ),
                  title: const Text('Daily workout reminder'),
                  subtitle: Text(
                    'Uses ${profile?.preferredReminderTime ?? '18:00'} in this device’s local time. Android may deliver inexact reminders later.',
                  ),
                  secondary: const Icon(Icons.notifications_active_outlined),
                ),
                SwitchListTile(
                  value: preferences['weeklyReviewEnabled'] == true,
                  onChanged: user == null
                      ? null
                      : (value) =>
                            _setWeeklyReview(context, ref, user.uid, value),
                  title: const Text('Sunday weekly review'),
                  subtitle: const Text(
                    'Create an account summary from your saved logs at 09:00 in your profile timezone. Push delivery is optional and requires device permission.',
                  ),
                  secondary: const Icon(Icons.summarize_outlined),
                ),
                if (user != null && profile != null)
                  ListTile(
                    leading: const Icon(Icons.schedule_outlined),
                    title: const Text('Reminder time'),
                    subtitle: Text(profile.preferredReminderTime),
                    onTap: () => _setReminderTime(
                      context,
                      ref,
                      user.uid,
                      profile,
                      preferences['remindersEnabled'] == true,
                    ),
                  ),
                if (user != null)
                  ListTile(
                    leading: const Icon(Icons.palette_outlined),
                    title: const Text('Theme'),
                    trailing: DropdownButton<String>(
                      value:
                          [
                            'system',
                            'light',
                            'dark',
                          ].contains(preferences['theme'])
                          ? preferences['theme'] as String
                          : 'system',
                      underline: const SizedBox.shrink(),
                      items: const [
                        DropdownMenuItem(
                          value: 'system',
                          child: Text('System'),
                        ),
                        DropdownMenuItem(value: 'light', child: Text('Light')),
                        DropdownMenuItem(value: 'dark', child: Text('Dark')),
                      ],
                      onChanged: (value) async {
                        if (value == null) return;
                        await ref
                            .read(profileRepositoryProvider)
                            .saveThemePreference(user.uid, value);
                        ref.invalidate(currentPreferencesProvider);
                      },
                    ),
                  ),
                const Divider(height: 1),
                const _SettingsSection('Account & connections'),
                ListTile(
                  leading: const Icon(Icons.privacy_tip_outlined),
                  title: const Text('Privacy and health information'),
                  onTap: () => context.push('/privacy'),
                ),
                ListTile(
                  leading: const Icon(Icons.favorite_border),
                  title: const Text('Health data connection'),
                  subtitle: const Text(
                    'Read your recent steps, workouts, and heart-rate samples.',
                  ),
                  onTap: () => context.push('/health'),
                ),
                ListTile(
                  leading: const Icon(Icons.auto_awesome_outlined),
                  title: const Text('AI coach'),
                  subtitle: const Text(
                    'Ask for fitness education and training guidance based on your profile.',
                  ),
                  onTap: () => context.go('/coach'),
                ),
                ListTile(
                  leading: const Icon(Icons.checklist_outlined),
                  title: const Text('Personal habits'),
                  subtitle: const Text(
                    'Create goals and check in on dates you choose.',
                  ),
                  onTap: () => context.go('/habits'),
                ),
                ListTile(
                  leading: const Icon(Icons.ios_share_outlined),
                  title: const Text('Export my data'),
                  subtitle: const Text(
                    'Create a ZIP with your account records and private photos and route files.',
                  ),
                  onTap: () => _exportData(context, ref),
                ),
                ListTile(
                  leading: Icon(
                    Icons.delete_forever_outlined,
                    color: Theme.of(context).colorScheme.error,
                  ),
                  title: const Text('Delete account and data'),
                  subtitle: const Text(
                    'Permanently remove your account, records and private media.',
                  ),
                  onTap: () => _confirmDeletion(context, ref),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: ListTile(
              leading: const Icon(Icons.logout),
              title: const Text('Sign out'),
              onTap: () async {
                if (user != null) {
                  try {
                    await FcmRegistrationService(
                      FirebaseFirestore.instance,
                      FirebaseMessaging.instance,
                    ).unregister(user.uid);
                  } catch (_) {}
                }
                await ref.read(authRepositoryProvider).signOut();
                if (context.mounted) context.go('/sign-in');
              },
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _updateConsent(
    BuildContext context,
    WidgetRef ref,
    bool value,
  ) async {
    final user = ref.read(authStateProvider).value;
    if (user == null) return;
    try {
      final profile = ref.read(currentProfileProvider).value!;
      await ref
          .read(profileRepositoryProvider)
          .saveConsent(user.uid, 'aiProcessing', value);
      await ref
          .read(profileRepositoryProvider)
          .saveOnboarding(
            user.uid,
            profile.copyWith(aiProcessingConsent: value),
          );
      ref.invalidate(currentProfileProvider);
    } catch (error) {
      if (context.mounted)
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Consent could not be saved: $error')),
        );
    }
  }

  Future<void> _updateProfileConsent(
    BuildContext context,
    WidgetRef ref,
    UserProfile Function(UserProfile) update,
    String key,
    bool value,
  ) async {
    final user = ref.read(authStateProvider).value;
    final profile = ref.read(currentProfileProvider).value;
    if (user == null || profile == null) return;
    try {
      await ref
          .read(profileRepositoryProvider)
          .saveConsent(user.uid, key, value);
      await ref
          .read(profileRepositoryProvider)
          .saveOnboarding(user.uid, update(profile));
      ref.invalidate(currentProfileProvider);
    } catch (error) {
      if (context.mounted)
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Privacy choice could not be saved: $error')),
        );
    }
  }

  Future<void> _setWorkoutReminder(
    BuildContext context,
    WidgetRef ref,
    String uid,
    String time,
    bool enabled,
  ) async {
    try {
      if (enabled) {
        final granted = await LocalReminderService.instance.requestPermission();
        if (!granted)
          throw StateError(
            'Notification permission was not granted. You can enable it in device settings.',
          );
        await LocalReminderService.instance.scheduleDailyWorkoutReminder(time);
      } else {
        await LocalReminderService.instance.cancelDailyWorkoutReminder();
      }
      await ref
          .read(profileRepositoryProvider)
          .saveReminderPreference(uid, enabled);
      ref.invalidate(currentPreferencesProvider);
    } catch (error) {
      if (context.mounted)
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Reminder setting could not be applied: $error'),
          ),
        );
    }
  }

  Future<void> _setReminderTime(
    BuildContext context,
    WidgetRef ref,
    String uid,
    UserProfile profile,
    bool remindersEnabled,
  ) async {
    final current = profile.preferredReminderTime.split(':');
    final initial = TimeOfDay(
      hour: int.tryParse(current.first) ?? 18,
      minute: current.length > 1 ? int.tryParse(current[1]) ?? 0 : 0,
    );
    final selected = await showTimePicker(
      context: context,
      initialTime: initial,
    );
    if (selected == null) return;
    final time =
        '${selected.hour.toString().padLeft(2, '0')}:${selected.minute.toString().padLeft(2, '0')}';
    try {
      await ref
          .read(profileRepositoryProvider)
          .saveOnboarding(uid, profile.copyWith(preferredReminderTime: time));
      if (remindersEnabled)
        await LocalReminderService.instance.scheduleDailyWorkoutReminder(time);
      ref.invalidate(currentProfileProvider);
      if (context.mounted)
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Reminder time updated.')));
    } catch (error) {
      if (context.mounted)
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Reminder time could not be updated: $error')),
        );
    }
  }

  Future<void> _setWeeklyReview(
    BuildContext context,
    WidgetRef ref,
    String uid,
    bool enabled,
  ) async {
    try {
      if (enabled) {
        final registered = await FcmRegistrationService(
          FirebaseFirestore.instance,
          FirebaseMessaging.instance,
        ).requestAndRegister(uid);
        if (!registered)
          throw StateError(
            'Notification permission or an FCM token is unavailable on this device. The weekly review can only be enabled after notification access is granted.',
          );
      }
      await ref
          .read(profileRepositoryProvider)
          .saveWeeklyReviewPreference(uid, enabled);
      ref.invalidate(currentPreferencesProvider);
    } catch (error) {
      if (context.mounted)
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Weekly review setting could not be applied: $error'),
          ),
        );
    }
  }

  Future<void> _exportData(BuildContext context, WidgetRef ref) async {
    final uid = ref.read(authStateProvider).value?.uid;
    if (uid == null) return;
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => const AlertDialog(
        content: Row(
          children: [
            CircularProgressIndicator(),
            SizedBox(width: 18),
            Expanded(child: Text('Preparing your account archive…')),
          ],
        ),
      ),
    );
    Uint8List bytes;
    try {
      bytes = await AccountExportService(
        FirebaseFirestore.instance,
        FirebaseStorage.instance,
      ).buildArchive(uid);
    } catch (error) {
      if (!context.mounted) return;
      Navigator.of(context, rootNavigator: true).pop();
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Account export failed: $error')));
      return;
    }
    if (!context.mounted) return;
    Navigator.of(context, rootNavigator: true).pop();
    try {
      await SharePlus.instance.share(
        ShareParams(
          files: [XFile.fromData(bytes, mimeType: 'application/zip')],
          fileNameOverrides: ['fitforge-account-export.zip'],
          title: 'FitForge account export',
        ),
      );
    } catch (error) {
      if (context.mounted)
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'The archive was created but the share sheet could not open: $error',
            ),
          ),
        );
    }
  }

  Future<void> _confirmDeletion(BuildContext context, WidgetRef ref) async {
    final user = ref.read(authStateProvider).value;
    if (user == null) return;
    await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => DeleteAccountDialog(
        passwordRequired: user.providerData.any(
          (provider) => provider.providerId == 'password',
        ),
      ),
    );
  }
}

class _SettingsSection extends StatelessWidget {
  const _SettingsSection(this.title);
  final String title;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(20, 22, 20, 8),
    child: Align(
      alignment: Alignment.centerLeft,
      child: Text(
        title.toUpperCase(),
        style: Theme.of(context).textTheme.labelMedium?.copyWith(
          color: Theme.of(context).colorScheme.secondary,
          letterSpacing: 1,
        ),
      ),
    ),
  );
}
