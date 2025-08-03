import 'sensor_event.dart';

class AppPermission {
  final String appName;
  final String packageName;
  final Map<SensorType, bool> permissions;
  final String? appIcon;

  AppPermission({
    required this.appName,
    required this.packageName,
    required this.permissions,
    this.appIcon,
  });

  bool hasPermission(SensorType sensorType) {
    return permissions[sensorType] ?? false;
  }

  int get totalPermissions {
    return permissions.values.where((granted) => granted).length;
  }
}