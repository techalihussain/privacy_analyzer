import 'package:hive/hive.dart';

part 'sensor_event.g.dart';

@HiveType(typeId: 0)
class SensorEvent extends HiveObject {
  @HiveField(0)
  final String appName;

  @HiveField(1)
  final String packageName;

  @HiveField(2)
  final SensorType sensorType;

  @HiveField(3)
  final DateTime timestamp;

  @HiveField(4)
  final bool isActive;

  @HiveField(5)
  final int duration; // in milliseconds

  SensorEvent({
    required this.appName,
    required this.packageName,
    required this.sensorType,
    required this.timestamp,
    required this.isActive,
    this.duration = 0,
  });

  @override
  String toString() {
    return 'SensorEvent(app: $appName, sensor: $sensorType, active: $isActive, time: $timestamp)';
  }
}

@HiveType(typeId: 1)
enum SensorType {
  @HiveField(0)
  microphone,

  @HiveField(1)
  camera,

  @HiveField(2)
  location,

  @HiveField(3)
  clipboard,
}

extension SensorTypeExtension on SensorType {
  String get displayName {
    switch (this) {
      case SensorType.microphone:
        return 'Microphone';
      case SensorType.camera:
        return 'Camera';
      case SensorType.location:
        return 'Location';
      case SensorType.clipboard:
        return 'Clipboard';
    }
  }

  String get icon {
    switch (this) {
      case SensorType.microphone:
        return '🎤';
      case SensorType.camera:
        return '📷';
      case SensorType.location:
        return '📍';
      case SensorType.clipboard:
        return '📋';
    }
  }
}