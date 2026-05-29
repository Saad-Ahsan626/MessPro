import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;
import 'package:timezone/data/latest.dart' as tz_data;

/// Notification IDs — unique per notification type
class NotificationIds {
  static const int weeklyReminder = 1001;
}

/// Payload constants — used for navigation on tap
class NotificationPayloads {
  static const String weeklyScreen = 'weekly_screen';
}

class LocalNotificationService {
  LocalNotificationService._();

  static final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  // Callback — called when user taps a notification
  // Set this in main.dart before initialize()
  static void Function(String? payload)? onNotificationTap;

  // ─────────────────────────────────────
  // INITIALIZE
  // Call once in main.dart
  // ─────────────────────────────────────
  static Future<void> initialize() async {
    // Initialize timezone database
    tz_data.initializeTimeZones();
    tz.setLocalLocation(tz.getLocation('Asia/Karachi'));

    // Android initialization settings
    const androidSettings = AndroidInitializationSettings(
      '@mipmap/ic_launcher',
    );

    // Initialization settings
    const initSettings = InitializationSettings(
      android: androidSettings,
    );

    // Initialize plugin
    await _plugin.initialize(
      settings: initSettings,
      onDidReceiveNotificationResponse: (details) {
        // User tapped notification
        onNotificationTap?.call(details.payload);
      },
    );


    // Create notification channel for Android 8+
    await _createNotificationChannel();

    debugPrint('LocalNotificationService initialized');
  }

  // ─────────────────────────────────────
  // CREATE ANDROID NOTIFICATION CHANNEL
  // Required for Android 8.0+
  // ─────────────────────────────────────
  static Future<void> _createNotificationChannel() async {
    const channel = AndroidNotificationChannel(
      'messpro_reminders',           // channel ID
      'MessPro Reminders',           // channel name (shown in settings)
      description:
          'Weekly reminders to mark your mess attendance for the week.',
      importance: Importance.high,
      playSound: true,
      enableVibration: true,
    );

    await _plugin
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>()
        ?.createNotificationChannel(channel);
  }

  // ─────────────────────────────────────
  // REQUEST PERMISSIONS (Android 13+)
  // ─────────────────────────────────────
  static Future<bool> requestPermissions() async {
    final android = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();

    final granted = await android?.requestNotificationsPermission();
    final exactAlarmGranted =
        await android?.requestExactAlarmsPermission();


    debugPrint(
      'Notification permission: $granted, '
      'Exact alarm: $exactAlarmGranted',
    );

    return granted ?? false;
  }

  // ─────────────────────────────────────
  // SCHEDULE WEEKLY REMINDER
  // Every Sunday at 8:00 PM Pakistan time
  // This is a repeating weekly notification
  // ─────────────────────────────────────
  static Future<void> scheduleWeeklyReminder() async {
    // Cancel any existing weekly reminder first
    await cancelWeeklyReminder();

    // Get next Sunday at 8:00 PM Pakistan time
    final scheduledTime = _nextSundayAt8PM();

    // Notification details
    const androidDetails = AndroidNotificationDetails(
      'messpro_reminders',
      'MessPro Reminders',
      channelDescription:
          'Weekly reminders to mark your mess attendance.',
      importance: Importance.high,
      priority: Priority.high,
      playSound: true,
      enableVibration: true,
      color: Color(0xFF2E7D32),
      largeIcon: DrawableResourceAndroidBitmap('@mipmap/ic_launcher'),
      styleInformation: BigTextStyleInformation(
        'Open the app and mark which days you will eat lunch and dinner '
        'for the coming week. Default is absent — you must mark to be counted!',
        htmlFormatBigText: false,
        contentTitle: '🍽️ Mark Your Meals for Next Week!',
        summaryText: 'MessPro Weekly Reminder',
      ),
    );

    const notificationDetails = NotificationDetails(
      android: androidDetails,
    );

    // Schedule as weekly repeating
    await _plugin.zonedSchedule(
      id: NotificationIds.weeklyReminder,
      title: '🍽️ Mark Your Meals for Next Week!',
      body: 'Tap to mark your lunch and dinner for the coming week.',
      scheduledDate: scheduledTime,
      notificationDetails: notificationDetails,
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      matchDateTimeComponents: DateTimeComponents.dayOfWeekAndTime,
      payload: NotificationPayloads.weeklyScreen,
    );



    debugPrint(
      'Weekly reminder scheduled for: '
      '${scheduledTime.toLocal()}',
    );
  }

  // ─────────────────────────────────────
  // CANCEL WEEKLY REMINDER
  // Called on logout so logged-out
  // students don't get reminders
  // ─────────────────────────────────────
  static Future<void> cancelWeeklyReminder() async {
    await _plugin.cancel(id: NotificationIds.weeklyReminder);
    debugPrint('Weekly reminder cancelled');
  }


  // ─────────────────────────────────────
  // CANCEL ALL NOTIFICATIONS
  // ─────────────────────────────────────
  static Future<void> cancelAll() async {
    await _plugin.cancelAll();
    debugPrint('All notifications cancelled');
  }

  // ─────────────────────────────────────
  // SHOW IMMEDIATE NOTIFICATION
  // Used for testing
  // ─────────────────────────────────────
  static Future<void> showTestNotification() async {
    const androidDetails = AndroidNotificationDetails(
      'messpro_reminders',
      'MessPro Reminders',
      importance: Importance.high,
      priority: Priority.high,
      playSound: true,
    );

    await _plugin.show(
      id: 9999,
      title: '🍽️ [Test] Mark Your Meals for Next Week!',
      body: 'This is a test notification from MessPro.',
      notificationDetails: const NotificationDetails(android: androidDetails),
      payload: NotificationPayloads.weeklyScreen,
    );

  }

  // ─────────────────────────────────────
  // CHECK IF NOTIFICATION WAS TAPPED
  // WHEN APP WAS TERMINATED
  // ─────────────────────────────────────
  static Future<String?> getInitialNotificationPayload() async {
    final details =
        await _plugin.getNotificationAppLaunchDetails();
    if (details?.didNotificationLaunchApp == true) {
      return details?.notificationResponse?.payload;
    }
    return null;
  }

  // ─────────────────────────────────────
  // HELPER — Next Sunday at 8:00 PM PKT
  // ─────────────────────────────────────
  static tz.TZDateTime _nextSundayAt8PM() {
    final karachi = tz.getLocation('Asia/Karachi');
    var now = tz.TZDateTime.now(karachi);

    // Find next Sunday
    // DateTime weekday: Monday=1 ... Sunday=7
    var daysUntilSunday = DateTime.sunday - now.weekday;
    if (daysUntilSunday < 0) daysUntilSunday += 7;

    // If today is Sunday but it's already past 8 PM,
    // schedule for next Sunday
    if (daysUntilSunday == 0 && now.hour >= 20) {
      daysUntilSunday = 7;
    }

    // Use add(Duration) so Dart handles month/year rollovers correctly.
    // Direct arithmetic (now.day + daysUntilSunday) overflows at month
    // boundaries (e.g. May 30 + 5 = day 35, which is invalid).
    final target = now.add(Duration(days: daysUntilSunday));

    return tz.TZDateTime(
      karachi,
      target.year,
      target.month,
      target.day,
      20, // 8 PM
      0,
      0,
    );
  }
}