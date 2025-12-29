import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

class NotificationService {
  static final FlutterLocalNotificationsPlugin
      _flutterLocalNotificationsPlugin = FlutterLocalNotificationsPlugin();

  // Initialize the notification service
  static Future<void> init() async {
    // Android settings
    const AndroidInitializationSettings androidInitializationSettings =
        AndroidInitializationSettings('@mipmap/ic_launcher');

    // Initialize plugin
    const InitializationSettings initializationSettings = InitializationSettings(
      android: androidInitializationSettings,
    );

    await _flutterLocalNotificationsPlugin.initialize(
      initializationSettings,
    );

    // Initialize timezone data
    tz.initializeTimeZones();
    
    // ✅ ADD THIS: Create notification channel
    await _createNotificationChannel();
  }

  // ✅ ADD THIS METHOD: Create notification channel
  static Future<void> _createNotificationChannel() async {
    const AndroidNotificationChannel channel = AndroidNotificationChannel(
      'habit_channel_id', // Channel ID
      'Habit Reminders', // Channel Name
      description: 'Notifications for habit reminders',
      importance: Importance.max,
      playSound: true,
      enableVibration: true,
    );

    await _flutterLocalNotificationsPlugin
        .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
        ?.createNotificationChannel(channel);
  }

  /// Schedule a daily notification at the given time
  static Future<void> scheduleDailyNotification({
    required int id,
    required String title,
    required String body,
    required TimeOfDay time,
  }) async {
    final now = tz.TZDateTime.now(tz.local);

    // Scheduled time today
    tz.TZDateTime scheduledDate = tz.TZDateTime(
      tz.local,
      now.year,
      now.month,
      now.day,
      time.hour,
      time.minute,
    );

    // If the scheduled time is before now, schedule for tomorrow
    if (scheduledDate.isBefore(now)) {
      scheduledDate = scheduledDate.add(const Duration(days: 1));
    }

    // ✅ USE CORRECT CHANNEL ID
    const AndroidNotificationDetails androidNotificationDetails =
        AndroidNotificationDetails(
      'habit_channel_id', // Must match channel ID above
      'Habit Reminders',
      channelDescription: 'Daily habit reminders',
      importance: Importance.max,
      priority: Priority.high,
      playSound: true,
    );

    // Schedule notification
    await _flutterLocalNotificationsPlugin.zonedSchedule(
      id,
      title,
      body,
      scheduledDate,
      const NotificationDetails(
        android: androidNotificationDetails,
      ),
      androidAllowWhileIdle: true,
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.absoluteTime,
      matchDateTimeComponents: DateTimeComponents.time,
    );
  }

  // ✅ ADD: Test notification
  static Future<void> showTestNotification() async {
    const AndroidNotificationDetails androidNotificationDetails =
        AndroidNotificationDetails(
      'habit_channel_id',
      'Habit Reminders',
      channelDescription: 'Test notification',
      importance: Importance.max,
      priority: Priority.high,
      playSound: true,
    );

    await _flutterLocalNotificationsPlugin.show(
      99999,
      'Test Notification',
      'Notifications are working!',
      const NotificationDetails(android: androidNotificationDetails),
    );
  }

  /// Cancel all notifications
  static Future<void> cancelAllNotifications() async {
    await _flutterLocalNotificationsPlugin.cancelAll();
  }
}