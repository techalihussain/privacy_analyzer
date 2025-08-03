import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/app_permission.dart';
import '../models/sensor_event.dart';
import '../services/sensor_monitor_service.dart';

class PermissionsScreen extends StatelessWidget {
  const PermissionsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('App Permissions'),
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
      ),
      body: Consumer<SensorMonitorService>(
        builder: (context, service, child) {
          final apps = service.appsWithPermissions;
          
          if (apps.isEmpty) {
            return const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.security, size: 64, color: Colors.grey),
                  SizedBox(height: 16),
                  Text('No app permissions found'),
                  Text('Start monitoring to load app permissions'),
                ],
              ),
            );
          }

          return Column(
            children: [
              _PermissionsSummary(apps: apps),
              Expanded(
                child: ListView.builder(
                  itemCount: apps.length,
                  itemBuilder: (context, index) {
                    final app = apps[index];
                    return _AppPermissionTile(app: app);
                  },
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _PermissionsSummary extends StatelessWidget {
  final List<AppPermission> apps;

  const _PermissionsSummary({required this.apps});

  @override
  Widget build(BuildContext context) {
    final micCount = apps.where((app) => app.hasPermission(SensorType.microphone)).length;
    final cameraCount = apps.where((app) => app.hasPermission(SensorType.camera)).length;
    final locationCount = apps.where((app) => app.hasPermission(SensorType.location)).length;
    final clipboardCount = apps.where((app) => app.hasPermission(SensorType.clipboard)).length;

    return Card(
      margin: const EdgeInsets.all(16.0),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Permissions Summary',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 12),
            LayoutBuilder(
              builder: (context, constraints) {
                final isWide = constraints.maxWidth > 600;
                if (isWide) {
                  return Row(
                    children: [
                      Expanded(
                        child: _SummaryItem(
                          icon: '🎤',
                          label: 'Microphone',
                          count: micCount,
                        ),
                      ),
                      Expanded(
                        child: _SummaryItem(
                          icon: '📷',
                          label: 'Camera',
                          count: cameraCount,
                        ),
                      ),
                      Expanded(
                        child: _SummaryItem(
                          icon: '📍',
                          label: 'Location',
                          count: locationCount,
                        ),
                      ),
                      Expanded(
                        child: _SummaryItem(
                          icon: '📋',
                          label: 'Clipboard',
                          count: clipboardCount,
                        ),
                      ),
                    ],
                  );
                } else {
                  return Column(
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: _SummaryItem(
                              icon: '🎤',
                              label: 'Microphone',
                              count: micCount,
                            ),
                          ),
                          Expanded(
                            child: _SummaryItem(
                              icon: '📷',
                              label: 'Camera',
                              count: cameraCount,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(
                            child: _SummaryItem(
                              icon: '📍',
                              label: 'Location',
                              count: locationCount,
                            ),
                          ),
                          Expanded(
                            child: _SummaryItem(
                              icon: '📋',
                              label: 'Clipboard',
                              count: clipboardCount,
                            ),
                          ),
                        ],
                      ),
                    ],
                  );
                }
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _SummaryItem extends StatelessWidget {
  final String icon;
  final String label;
  final int count;

  const _SummaryItem({
    required this.icon,
    required this.label,
    required this.count,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(icon, style: const TextStyle(fontSize: 24)),
        const SizedBox(height: 4),
        Text(
          '$count',
          style: Theme.of(context).textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),
        Text(
          label,
          style: Theme.of(context).textTheme.bodySmall,
          textAlign: TextAlign.center,
        ),
      ],
    );
  }
}

class _AppPermissionTile extends StatelessWidget {
  final AppPermission app;

  const _AppPermissionTile({required this.app});

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 4.0),
      child: ExpansionTile(
        leading: CircleAvatar(
          child: Text(
            app.appName.isNotEmpty ? app.appName[0].toUpperCase() : '?',
          ),
        ),
        title: Text(app.appName),
        subtitle: Text(
          '${app.totalPermissions} permissions • ${app.packageName}',
          overflow: TextOverflow.ellipsis,
        ),
        trailing: _PermissionBadges(app: app),
        children: [
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Package: ${app.packageName}',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(height: 12),
                const Text(
                  'Permissions:',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                ...SensorType.values.map((sensorType) {
                  final hasPermission = app.hasPermission(sensorType);
                  return ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Text(sensorType.icon),
                    title: Text(sensorType.displayName),
                    trailing: Icon(
                      hasPermission ? Icons.check_circle : Icons.cancel,
                      color: hasPermission ? Colors.green : Colors.red,
                    ),
                  );
                }),
                const SizedBox(height: 8),
                Consumer<SensorMonitorService>(
                  builder: (context, service, child) {
                    final recentEvents = service.getEventsForApp(app.packageName);
                    return Text(
                      'Recent activity: ${recentEvents.length} events',
                      style: Theme.of(context).textTheme.bodySmall,
                    );
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _PermissionBadges extends StatelessWidget {
  final AppPermission app;

  const _PermissionBadges({required this.app});

  @override
  Widget build(BuildContext context) {
    final grantedPermissions = SensorType.values
        .where((sensor) => app.hasPermission(sensor))
        .toList();

    if (grantedPermissions.isEmpty) {
      return const SizedBox.shrink();
    }

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: grantedPermissions.take(3).map((sensor) {
        return Padding(
          padding: const EdgeInsets.only(left: 2.0),
          child: Text(
            sensor.icon,
            style: const TextStyle(fontSize: 16),
          ),
        );
      }).toList(),
    );
  }
}