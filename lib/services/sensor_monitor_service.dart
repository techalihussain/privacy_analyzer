import 'dart:async';
import 'package:flutter/foundation.dart';
import '../models/sensor_event.dart';
import '../models/app_permission.dart';
import 'platform_channel_service.dart';
import 'notification_service.dart';
import '../data/database_helper.dart';

class SensorMonitorService extends ChangeNotifier {
  static final SensorMonitorService _instance = SensorMonitorService._internal();
  factory SensorMonitorService() => _instance;
  SensorMonitorService._internal();

  bool _isMonitoring = false;
  Map<SensorType, bool> _currentSensorStatus = {};
  List<AppPermission> _appsWithPermissions = [];
  StreamSubscription<SensorEvent>? _eventSubscription;

  bool get isMonitoring => _isMonitoring;
  Map<SensorType, bool> get currentSensorStatus => Map.from(_currentSensorStatus);
  List<AppPermission> get appsWithPermissions => List.from(_appsWithPermissions);

  Future<void> initialize() async {
    await _loadAppsWithPermissions();
    await _updateSensorStatus();
  }

  Future<bool> startMonitoring() async {
    if (_isMonitoring) return true;

    // Check if we have usage access permission
    final hasPermission = await PlatformChannelService.hasUsageAccessPermission();
    if (!hasPermission) {
      await PlatformChannelService.requestUsageAccessPermission();
      return false;
    }

    // Initialize platform monitoring
    final initialized = await PlatformChannelService.initializeMonitoring();
    if (!initialized) return false;

    // Start platform monitoring
    final started = await PlatformChannelService.startMonitoring();
    if (!started) return false;

    // Subscribe to sensor events
    _eventSubscription = PlatformChannelService.sensorEventStream.listen(
      _handleSensorEvent,
      onError: (error) {
        print('Error in sensor event stream: $error');
      },
    );

    _isMonitoring = true;
    notifyListeners();

    // Start periodic status updates
    _startPeriodicUpdates();

    return true;
  }

  Future<void> stopMonitoring() async {
    if (!_isMonitoring) return;

    await PlatformChannelService.stopMonitoring();
    await _eventSubscription?.cancel();
    _eventSubscription = null;

    _isMonitoring = false;
    _currentSensorStatus.clear();
    notifyListeners();
  }

  void _handleSensorEvent(SensorEvent event) async {
    // Store event in database
    await DatabaseHelper.addSensorEvent(event);

    // Update current sensor status
    _currentSensorStatus[event.sensorType] = event.isActive;
    notifyListeners();

    // Show notification if enabled
    await NotificationService.showSensorAccessAlert(event);

    // Log for debugging
    if (kDebugMode) {
      print('Sensor Event: ${event.toString()}');
    }
  }

  Future<void> _updateSensorStatus() async {
    if (!_isMonitoring) return;

    try {
      _currentSensorStatus = await PlatformChannelService.getCurrentSensorStatus();
      notifyListeners();
    } catch (e) {
      print('Error updating sensor status: $e');
    }
  }

  Future<void> _loadAppsWithPermissions() async {
    try {
      _appsWithPermissions = await PlatformChannelService.getAppsWithPermissions();
      notifyListeners();
    } catch (e) {
      print('Error loading apps with permissions: $e');
    }
  }

  void _startPeriodicUpdates() {
    Timer.periodic(const Duration(seconds: 5), (timer) {
      if (!_isMonitoring) {
        timer.cancel();
        return;
      }
      _updateSensorStatus();
    });

    // Refresh apps with permissions every minute
    Timer.periodic(const Duration(minutes: 1), (timer) {
      if (!_isMonitoring) {
        timer.cancel();
        return;
      }
      _loadAppsWithPermissions();
    });

    // Daily cleanup check (every hour)
    Timer.periodic(const Duration(hours: 1), (timer) {
      if (!_isMonitoring) {
        timer.cancel();
        return;
      }
      _performDailyCleanupIfNeeded();
    });
  }

  void _performDailyCleanupIfNeeded() async {
    final autoCleanupEnabled = DatabaseHelper.getSetting('auto_cleanup_enabled', defaultValue: true) ?? true;
    if (!autoCleanupEnabled) return;

    final lastCleanup = DatabaseHelper.getSetting('last_cleanup_date', defaultValue: '');
    final today = DateTime.now().toIso8601String().split('T')[0]; // YYYY-MM-DD format

    if (lastCleanup != today) {
      final retentionDays = DatabaseHelper.getDataRetentionDays();
      await DatabaseHelper.clearOldEvents(daysToKeep: retentionDays);
      await DatabaseHelper.setSetting('last_cleanup_date', today);
      
      if (kDebugMode) {
        print('Daily cleanup performed: removed events older than $retentionDays days');
      }
    }
  }

  // Analytics methods
  List<SensorEvent> getRecentEvents({int hours = 24}) {
    final cutoff = DateTime.now().subtract(Duration(hours: hours));
    return DatabaseHelper.getSensorEventsInRange(cutoff, DateTime.now());
  }

  Map<String, int> getTopAppsUsage({int days = 7}) {
    return DatabaseHelper.getAppUsageCount(lastDays: days);
  }

  Map<SensorType, int> getSensorUsageStats({int days = 7}) {
    return DatabaseHelper.getSensorUsageCount(lastDays: days);
  }

  List<SensorEvent> getEventsForApp(String packageName) {
    return DatabaseHelper.getSensorEventsByApp(packageName);
  }

  List<SensorEvent> getEventsForSensor(SensorType sensorType) {
    return DatabaseHelper.getSensorEventsByType(sensorType);
  }

  // Settings
  Future<void> clearAllData() async {
    await DatabaseHelper.clearAllEvents();
    notifyListeners();
  }

  Future<void> clearOldData({int daysToKeep = 30}) async {
    await DatabaseHelper.clearOldEvents(daysToKeep: daysToKeep);
    notifyListeners();
  }

  Future<bool> checkUsageAccessPermission() async {
    try {
      return await PlatformChannelService.hasUsageAccessPermission();
    } catch (e) {
      print('Error checking usage access permission: $e');
      return false;
    }
  }

  Future<void> requestUsageAccessPermission() async {
    try {
      await PlatformChannelService.requestUsageAccessPermission();
    } catch (e) {
      print('Error requesting usage access permission: $e');
    }
  }

  @override
  void dispose() {
    stopMonitoring();
    super.dispose();
  }
}