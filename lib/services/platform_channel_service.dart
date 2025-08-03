import 'package:flutter/services.dart';
import '../models/sensor_event.dart';
import '../models/app_permission.dart';

class PlatformChannelService {
  static const MethodChannel _channel = MethodChannel('privacy_analyzer/sensor_monitor');
  static const EventChannel _eventChannel = EventChannel('privacy_analyzer/sensor_events');

  // Initialize the native monitoring service
  static Future<bool> initializeMonitoring() async {
    try {
      final result = await _channel.invokeMethod('initializeMonitoring');
      return result ?? false;
    } catch (e) {
      print('Error initializing monitoring: $e');
      return false;
    }
  }

  // Start monitoring sensors
  static Future<bool> startMonitoring() async {
    try {
      final result = await _channel.invokeMethod('startMonitoring');
      return result ?? false;
    } catch (e) {
      print('Error starting monitoring: $e');
      return false;
    }
  }

  // Stop monitoring sensors
  static Future<bool> stopMonitoring() async {
    try {
      final result = await _channel.invokeMethod('stopMonitoring');
      return result ?? false;
    } catch (e) {
      print('Error stopping monitoring: $e');
      return false;
    }
  }

  // Get current sensor status
  static Future<Map<SensorType, bool>> getCurrentSensorStatus() async {
    try {
      final result = await _channel.invokeMethod('getCurrentSensorStatus');
      if (result is Map) {
        return {
          SensorType.microphone: result['microphone'] ?? false,
          SensorType.camera: result['camera'] ?? false,
          SensorType.location: result['location'] ?? false,
          SensorType.clipboard: result['clipboard'] ?? false,
        };
      }
    } catch (e) {
      print('Error getting sensor status: $e');
    }
    return {
      SensorType.microphone: false,
      SensorType.camera: false,
      SensorType.location: false,
      SensorType.clipboard: false,
    };
  }

  // Get list of apps with permissions
  static Future<List<AppPermission>> getAppsWithPermissions() async {
    try {
      final result = await _channel.invokeMethod('getAppsWithPermissions');
      if (result is List) {
        return result.map((app) {
          final appData = Map<String, dynamic>.from(app);
          return AppPermission(
            appName: appData['appName'] ?? 'Unknown',
            packageName: appData['packageName'] ?? '',
            permissions: {
              SensorType.microphone: appData['hasMicPermission'] ?? false,
              SensorType.camera: appData['hasCameraPermission'] ?? false,
              SensorType.location: appData['hasLocationPermission'] ?? false,
              SensorType.clipboard: appData['hasClipboardPermission'] ?? false,
            },
            appIcon: appData['appIcon'],
          );
        }).toList();
      }
    } catch (e) {
      print('Error getting apps with permissions: $e');
    }
    return [];
  }

  // Check if usage access permission is granted
  static Future<bool> hasUsageAccessPermission() async {
    try {
      final result = await _channel.invokeMethod('hasUsageAccessPermission');
      return result ?? false;
    } catch (e) {
      print('Error checking usage access permission: $e');
      return false;
    }
  }

  // Request usage access permission
  static Future<void> requestUsageAccessPermission() async {
    try {
      await _channel.invokeMethod('requestUsageAccessPermission');
    } catch (e) {
      print('Error requesting usage access permission: $e');
    }
  }

  // Stream of sensor events
  static Stream<SensorEvent> get sensorEventStream {
    return _eventChannel.receiveBroadcastStream().map((event) {
      final eventData = Map<String, dynamic>.from(event);
      return SensorEvent(
        appName: eventData['appName'] ?? 'Unknown',
        packageName: eventData['packageName'] ?? '',
        sensorType: _parseSensorType(eventData['sensorType']),
        timestamp: DateTime.fromMillisecondsSinceEpoch(eventData['timestamp'] ?? 0),
        isActive: eventData['isActive'] ?? false,
        duration: eventData['duration'] ?? 0,
      );
    });
  }

  static SensorType _parseSensorType(String? type) {
    switch (type?.toLowerCase()) {
      case 'microphone':
        return SensorType.microphone;
      case 'camera':
        return SensorType.camera;
      case 'location':
        return SensorType.location;
      case 'clipboard':
        return SensorType.clipboard;
      default:
        return SensorType.microphone;
    }
  }
}