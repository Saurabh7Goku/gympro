import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as timezone;

class LocalReminderService {
  LocalReminderService._();
  static final instance = LocalReminderService._();
  static const workoutReminderId = 4101;

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  bool _initialized = false;

  Future<void> initialize() async {
    if (_initialized || kIsWeb) return;
    const settings = InitializationSettings(
      android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      iOS: DarwinInitializationSettings(),
    );
    await _plugin.initialize(settings: settings);
    await _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >()
        ?.createNotificationChannel(
          const AndroidNotificationChannel(
            'weekly_reviews',
            'Weekly reviews',
            description:
                'A notification when your weekly FitForge review is ready.',
          ),
        );
    _initialized = true;
  }

  Future<bool> requestPermission() async {
    if (kIsWeb) return false;
    await initialize();
    if (defaultTargetPlatform == TargetPlatform.android) {
      final result = await _plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >()
          ?.requestNotificationsPermission();
      return result == true;
    }
    if (defaultTargetPlatform == TargetPlatform.iOS) {
      final result = await _plugin
          .resolvePlatformSpecificImplementation<
            IOSFlutterLocalNotificationsPlugin
          >()
          ?.requestPermissions(alert: true, badge: true, sound: true);
      return result == true;
    }
    return false;
  }

  Future<void> scheduleDailyWorkoutReminder(String time) async {
    if (kIsWeb)
      throw UnsupportedError(
        'Local workout reminders are available in the Android and iOS apps.',
      );
    await initialize();
    final parts = time.split(':');
    if (parts.length != 2)
      throw FormatException(
        'Reminder time must use 24-hour HH:mm format.',
        time,
      );
    final hour = int.tryParse(parts[0]);
    final minute = int.tryParse(parts[1]);
    if (hour == null ||
        minute == null ||
        hour < 0 ||
        hour > 23 ||
        minute < 0 ||
        minute > 59)
      throw FormatException(
        'Reminder time must use 24-hour HH:mm format.',
        time,
      );
    final now = timezone.TZDateTime.now(timezone.local);
    var scheduled = timezone.TZDateTime(
      timezone.local,
      now.year,
      now.month,
      now.day,
      hour,
      minute,
    );
    if (!scheduled.isAfter(now)) {
      final tomorrow = now.add(const Duration(days: 1));
      scheduled = timezone.TZDateTime(
        timezone.local,
        tomorrow.year,
        tomorrow.month,
        tomorrow.day,
        hour,
        minute,
      );
    }
    await _plugin.zonedSchedule(
      id: workoutReminderId,
      title: 'FitForge training reminder',
      body: 'Check your plan and choose a session that fits your day.',
      scheduledDate: scheduled,
      notificationDetails: const NotificationDetails(
        android: AndroidNotificationDetails(
          'workout_reminders',
          'Workout reminders',
          channelDescription:
              'Optional reminders to review your training plan.',
        ),
        iOS: DarwinNotificationDetails(),
      ),
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      matchDateTimeComponents: DateTimeComponents.time,
      payload: '/train',
    );
  }

  Future<void> cancelDailyWorkoutReminder() async {
    if (kIsWeb) return;
    await initialize();
    await _plugin.cancel(id: workoutReminderId);
  }
}
