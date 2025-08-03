import 'package:hive_flutter/hive_flutter.dart';
import '../models/sensor_event.dart';

class DatabaseHelper {
  static const String _sensorEventsBox = 'sensor_events';
  static const String _settingsBox = 'settings';

  static Future<void> initialize() async {
    await Hive.initFlutter();
    
    // Register adapters
    Hive.registerAdapter(SensorEventAdapter());
    Hive.registerAdapter(SensorTypeAdapter());
    
    // Open boxes
    await Hive.openBox<SensorEvent>(_sensorEventsBox);
    await Hive.openBox(_settingsBox);
  }

  static Box<SensorEvent> get sensorEventsBox => Hive.box<SensorEvent>(_sensorEventsBox);
  static Box get settingsBox => Hive.box(_settingsBox);

  // Sensor Events CRUD operations
  static Future<void> addSensorEvent(SensorEvent event) async {
    await sensorEventsBox.add(event);
  }

  static List<SensorEvent> getAllSensorEvents() {
    return sensorEventsBox.values.toList();
  }

  static List<SensorEvent> getSensorEventsByType(SensorType type) {
    return sensorEventsBox.values
        .where((event) => event.sensorType == type)
        .toList();
  }

  static List<SensorEvent> getSensorEventsByApp(String packageName) {
    return sensorEventsBox.values
        .where((event) => event.packageName == packageName)
        .toList();
  }

  static List<SensorEvent> getSensorEventsInRange(DateTime start, DateTime end) {
    return sensorEventsBox.values
        .where((event) => 
            event.timestamp.isAfter(start) && 
            event.timestamp.isBefore(end))
        .toList();
  }

  static Future<void> clearOldEvents({int daysToKeep = 30}) async {
    final cutoffDate = DateTime.now().subtract(Duration(days: daysToKeep));
    final keysToDelete = <int>[];
    
    for (int i = 0; i < sensorEventsBox.length; i++) {
      final event = sensorEventsBox.getAt(i);
      if (event != null && event.timestamp.isBefore(cutoffDate)) {
        keysToDelete.add(i);
      }
    }
    
    for (final key in keysToDelete.reversed) {
      await sensorEventsBox.deleteAt(key);
    }
  }

  static Future<void> clearAllEvents() async {
    await sensorEventsBox.clear();
  }

  // Settings operations
  static Future<void> setSetting(String key, dynamic value) async {
    await settingsBox.put(key, value);
  }

  static T? getSetting<T>(String key, {T? defaultValue}) {
    return settingsBox.get(key, defaultValue: defaultValue) as T?;
  }

  static bool getNotificationsEnabled() {
    return getSetting('notifications_enabled', defaultValue: true) ?? true;
  }

  static Future<void> setNotificationsEnabled(bool enabled) async {
    await setSetting('notifications_enabled', enabled);
  }

  static bool getDarkModeEnabled() {
    return getSetting('dark_mode_enabled', defaultValue: false) ?? false;
  }

  static Future<void> setDarkModeEnabled(bool enabled) async {
    await setSetting('dark_mode_enabled', enabled);
  }

  static int getDataRetentionDays() {
    return getSetting('data_retention_days', defaultValue: 30) ?? 30;
  }

  static Future<void> setDataRetentionDays(int days) async {
    await setSetting('data_retention_days', days);
  }

  static int getNotificationCooldownMinutes() {
    return getSetting('notification_cooldown_minutes', defaultValue: 5) ?? 5;
  }

  static Future<void> setNotificationCooldownMinutes(int minutes) async {
    await setSetting('notification_cooldown_minutes', minutes);
  }

  // Analytics helpers
  static Map<String, int> getAppUsageCount({int? lastDays}) {
    final events = lastDays != null 
        ? getSensorEventsInRange(
            DateTime.now().subtract(Duration(days: lastDays)),
            DateTime.now()
          )
        : getAllSensorEvents();
    
    final Map<String, int> appCounts = {};
    for (final event in events) {
      appCounts[event.appName] = (appCounts[event.appName] ?? 0) + 1;
    }
    
    return appCounts;
  }

  static Map<SensorType, int> getSensorUsageCount({int? lastDays}) {
    final events = lastDays != null 
        ? getSensorEventsInRange(
            DateTime.now().subtract(Duration(days: lastDays)),
            DateTime.now()
          )
        : getAllSensorEvents();
    
    final Map<SensorType, int> sensorCounts = {};
    for (final event in events) {
      sensorCounts[event.sensorType] = (sensorCounts[event.sensorType] ?? 0) + 1;
    }
    
    return sensorCounts;
  }
}