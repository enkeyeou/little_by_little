import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;

import '../habits/domain/models/habit.dart';
import 'reminder_plan.dart';
import 'reminders.dart';

/// Reminders as local notifications. They work offline.
class LocalReminders implements Reminders {
  final _plugin = FlutterLocalNotificationsPlugin();
  bool _ready = false;

  /// Runs one sync at a time, in the order asked.
  Future<void> _queue = Future.value();

  @override
  Future<void> sync(List<Habit> habits) {
    final snapshot = List.of(habits);
    return _queue = _queue.then((_) => _apply(snapshot));
  }

  Future<void> _apply(List<Habit> habits) async {
    final supported =
        !kIsWeb &&
        (defaultTargetPlatform == TargetPlatform.android ||
            defaultTargetPlatform == TargetPlatform.iOS ||
            defaultTargetPlatform == TargetPlatform.macOS);
    if (!supported) return;

    try {
      if (!_ready) {
        // Permission is asked for only once there is something to show.
        const darwin = DarwinInitializationSettings(
          requestAlertPermission: false,
          requestSoundPermission: false,
          requestBadgePermission: false,
        );
        await _plugin.initialize(
          settings: const InitializationSettings(
            android: AndroidInitializationSettings('ic_notification'),
            iOS: darwin,
            macOS: darwin,
          ),
        );
        _ready = true;
      }

      await _plugin.cancelAllPendingNotifications();

      final planned = planReminders(habits, now: DateTime.now());
      if (planned.isEmpty) return;
      await _requestPermission();

      for (final (id, reminder) in planned.indexed) {
        await _plugin.zonedSchedule(
          id: id,
          title: reminder.title,
          body: 'Time for your habit.',
          // A single moment, so UTC avoids needing the time zone's name.
          scheduledDate: tz.TZDateTime.from(reminder.when, tz.UTC),
          notificationDetails: const NotificationDetails(
            android: AndroidNotificationDetails(
              'habit_reminders',
              'Habit reminders',
            ),
            iOS: DarwinNotificationDetails(),
            macOS: DarwinNotificationDetails(),
          ),
          // Needs no special alarm permission; may arrive a little late.
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        );
      }
    } catch (error, stackTrace) {
      // A reminder problem must not get in the way of using the app.
      debugPrint('Failed to schedule reminders: $error');
      debugPrintStack(stackTrace: stackTrace);
    }
  }

  Future<void> _requestPermission() async {
    await _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >()
        ?.requestNotificationsPermission();
    await _plugin
        .resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin
        >()
        ?.requestPermissions(alert: true, sound: true);
    await _plugin
        .resolvePlatformSpecificImplementation<
          MacOSFlutterLocalNotificationsPlugin
        >()
        ?.requestPermissions(alert: true, sound: true);
  }
}
