import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import '../models/sensor_event.dart';
import '../data/database_helper.dart';

class NotificationService {
  static final FlutterLocalNotificationsPlugin _notifications = 
      FlutterLocalNotificationsPlugin();
  
  // Track last notification times to prevent spam
  static final Map<String, DateTime> _lastNotificationTimes = {};

  static Future<void> initialize() async {
    const androidSettings = AndroidInitializationSettings('@mipmap/ic_launcher');
    const initSettings = InitializationSettings(android: androidSettings);
    
    await _notifications.initialize(initSettings);
    
    // Request notification permissions
    await _notifications
        .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
        ?.requestNotificationsPermission();
  }

  static Future<void> showSensorAccessAlert(SensorEvent event) async {
    if (!DatabaseHelper.getNotificationsEnabled()) return;

    // Create unique key for this app-sensor combination
    final notificationKey = '${event.packageName}_${event.sensorType.name}';
    final now = DateTime.now();
    
    // Check if we've shown a notification for this app-sensor combo recently
    if (_lastNotificationTimes.containsKey(notificationKey)) {
      final lastTime = _lastNotificationTimes[notificationKey]!;
      final cooldownMinutes = DatabaseHelper.getNotificationCooldownMinutes();
      final cooldown = Duration(minutes: cooldownMinutes);
      if (now.difference(lastTime) < cooldown) {
        return; // Skip notification due to cooldown
      }
    }

    // Only show notification for active sensor usage, not when it stops
    if (!event.isActive) return;

    _lastNotificationTimes[notificationKey] = now;

    const androidDetails = AndroidNotificationDetails(
      'sensor_alerts',
      'Sensor Access Alerts',
      channelDescription: 'Notifications when apps access your sensors',
      importance: Importance.high,
      priority: Priority.high,
      showWhen: true,
      autoCancel: true,
    );

    const notificationDetails = NotificationDetails(android: androidDetails);

    final title = '🔒 Privacy Alert';
    final body = '${event.appName} is accessing your ${event.sensorType.displayName.toLowerCase()} ${event.sensorType.icon}';

    await _notifications.show(
      notificationKey.hashCode, // Use hash of key as unique ID
      title,
      body,
      notificationDetails,
    );
  }

  static Future<void> showDailySummary() async {
    if (!DatabaseHelper.getNotificationsEnabled()) return;
    if (!(DatabaseHelper.getSetting('daily_summary_enabled', defaultValue: false) ?? false)) return;

    final today = DateTime.now();
    final startOfDay = DateTime(today.year, today.month, today.day);
    final todayEvents = DatabaseHelper.getSensorEventsInRange(startOfDay, today);

    final appCounts = <String, int>{};
    final sensorCounts = <SensorType, int>{};

    for (final event in todayEvents) {
      appCounts[event.appName] = (appCounts[event.appName] ?? 0) + 1;
      sensorCounts[event.sensorType] = (sensorCounts[event.sensorType] ?? 0) + 1;
    }

    const androidDetails = AndroidNotificationDetails(
      'daily_summary',
      'Daily Privacy Summary',
      channelDescription: 'Daily summary of sensor usage',
      importance: Importance.defaultImportance,
      priority: Priority.defaultPriority,
      autoCancel: true,
    );

    const notificationDetails = NotificationDetails(android: androidDetails);

    String title = '📊 Daily Privacy Summary';
    String body;

    if (todayEvents.isEmpty) {
      body = 'Great! No sensor access detected today. Your privacy is secure! 🔒';
    } else {
      final totalAccesses = todayEvents.length;
      final topApp = appCounts.entries.reduce((a, b) => a.value > b.value ? a : b);
      final mostUsedSensor = sensorCounts.entries.reduce((a, b) => a.value > b.value ? a : b);
      
      body = '$totalAccesses sensor accesses today. Most active: ${topApp.key} (${topApp.value} times). '
             'Most used: ${mostUsedSensor.key.displayName} (${mostUsedSensor.value} times)';
    }

    await _notifications.show(
      999, // Unique ID for daily summary
      title,
      body,
      notificationDetails,
    );
  }

  static Future<void> scheduleDailySummaryNotification() async {
    // This would typically use a background scheduler like WorkManager
    // For demonstration, we'll show how it would work
    final now = DateTime.now();
    final scheduledTime = DateTime(now.year, now.month, now.day, 20, 0); // 8 PM
    
    // If it's already past 8 PM today, schedule for tomorrow
    final targetTime = scheduledTime.isBefore(now) 
        ? scheduledTime.add(const Duration(days: 1))
        : scheduledTime;
    
    // In a real implementation, you would use flutter_local_notifications scheduling
    // or a background task scheduler like WorkManager
    print('Daily summary scheduled for: $targetTime');
  }

  static Future<void> showPrivacyTip() async {
    if (!DatabaseHelper.getNotificationsEnabled()) return;

    final tips = [
      'Tip: Review app permissions regularly in Settings',
      'Tip: Revoke camera access for apps that don\'t need it',
      'Tip: Check which apps have location access',
      'Tip: Consider using app-specific permissions',
      'Tip: Monitor clipboard access by suspicious apps',
    ];

    final tip = tips[DateTime.now().day % tips.length];

    const androidDetails = AndroidNotificationDetails(
      'privacy_tips',
      'Privacy Tips',
      channelDescription: 'Helpful privacy tips',
      importance: Importance.low,
      priority: Priority.low,
    );

    const notificationDetails = NotificationDetails(android: androidDetails);

    await _notifications.show(
      998, // Unique ID for tips
      '🔒 Privacy Tip',
      tip,
      notificationDetails,
    );
  }

  static Future<void> cancelAllNotifications() async {
    await _notifications.cancelAll();
  }

  static Future<void> cancelNotification(int id) async {
    await _notifications.cancel(id);
  }
}