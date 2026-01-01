import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tz;
import 'package:timezone/timezone.dart' as tz;
import 'package:permission_handler/permission_handler.dart';

class NotificationService {
  static final FlutterLocalNotificationsPlugin
      _flutterLocalNotificationsPlugin = FlutterLocalNotificationsPlugin();

  // Initialize the notification service
  static Future<void> init() async {
    // ✅ FIX: Initialize timezone FIRST
    tz.initializeTimeZones();

    // Request notification permission
    await _requestPermission();

    // Android settings
    const AndroidInitializationSettings androidInitializationSettings =
        AndroidInitializationSettings('@mipmap/ic_launcher');

    const InitializationSettings initializationSettings =
        InitializationSettings(android: androidInitializationSettings);

    await _flutterLocalNotificationsPlugin.initialize(
      initializationSettings,
      onDidReceiveNotificationResponse: (NotificationResponse response) {
        print('Notification tapped: ${response.payload}');
      },
    );

    // Create notification channel
    await _createNotificationChannel();
  }

  // Request notification permission
  static Future<void> _requestPermission() async {
    try {
      final notificationStatus = await Permission.notification.request();

      if (notificationStatus.isGranted) {
        print('✅ Notification permission granted');
      } else {
        print('⚠️ Notification permission denied');
      }

      // Request exact alarm (optional – fallback exists)
      if (!await Permission.scheduleExactAlarm.isGranted) {
        await Permission.scheduleExactAlarm.request();
      }
    } catch (e) {
      print('❌ Error requesting permissions: $e');
    }
  }

  // Create notification channel
  static Future<void> _createNotificationChannel() async {
    final vibrationPattern = Int64List.fromList([0, 500, 1000, 500]);

    final AndroidNotificationChannel channel = AndroidNotificationChannel(
      'habit_channel_id',
      'Habit Reminders',
      description: 'Notifications for habit reminders',
      importance: Importance.max,
      playSound: true,
      enableVibration: true,
      vibrationPattern: vibrationPattern,
    );

    await _flutterLocalNotificationsPlugin
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>()
        ?.createNotificationChannel(channel);
  }

  /// Schedule a daily notification
  static Future<void> scheduleDailyNotification({
    required int id,
    required String title,
    required String body,
    required TimeOfDay time,
    String? payload,
  }) async {
    try {
      final now = tz.TZDateTime.now(tz.local);

      tz.TZDateTime scheduledDate = tz.TZDateTime(
        tz.local,
        now.year,
        now.month,
        now.day,
        time.hour,
        time.minute,
      );

      // ✅ FIX: If time passed → schedule tomorrow
      if (scheduledDate.isBefore(now)) {
        scheduledDate = scheduledDate.add(const Duration(days: 1));
      }

      final vibrationPattern = Int64List.fromList([0, 500, 1000, 500]);

      final androidNotificationDetails = AndroidNotificationDetails(
        'habit_channel_id',
        'Habit Reminders',
        channelDescription: 'Daily habit reminders',
        importance: Importance.max,
        priority: Priority.high,
        playSound: true,
        enableVibration: true,
        vibrationPattern: vibrationPattern,
        styleInformation: BigTextStyleInformation(body),
      );

      print('📅 Scheduling notification for $scheduledDate');

      await _flutterLocalNotificationsPlugin.zonedSchedule(
        id,
        title,
        body,
        scheduledDate,
        NotificationDetails(android: androidNotificationDetails),
        androidAllowWhileIdle: false,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
        matchDateTimeComponents: DateTimeComponents.time,
        payload: payload,
      );

      print('✅ Notification scheduled successfully');
    } catch (e) {
      print('❌ Error scheduling notification: $e');
    }
  }

  /// Check exact alarm permission
  static Future<bool> canScheduleExactAlarms() async {
    return Permission.scheduleExactAlarm.isGranted;
  }

  /// ✅ FIXED: Open app settings (no recursion, correct method)
  static Future<void> openNotificationSettings() async {
    await openAppSettings();
  }

  // Test notification
  static Future<void> showTestNotification() async {
    try {
      final androidNotificationDetails = AndroidNotificationDetails(
        'habit_channel_id',
        'Habit Reminders',
        importance: Importance.max,
        priority: Priority.high,
      );

      await _flutterLocalNotificationsPlugin.show(
        99999,
        'Test Notification',
        'Notifications are working!',
        NotificationDetails(android: androidNotificationDetails),
      );

      print('✅ Test notification shown');
    } catch (e) {
      print('❌ Test notification error: $e');
    }
  }

  static Future<void> cancelNotification(int id) async {
    await _flutterLocalNotificationsPlugin.cancel(id);
  }

  static Future<void> cancelAllNotifications() async {
    await _flutterLocalNotificationsPlugin.cancelAll();
  }

  static Future<List<PendingNotificationRequest>>
      getScheduledNotifications() async {
    return _flutterLocalNotificationsPlugin.pendingNotificationRequests();
  }
}
