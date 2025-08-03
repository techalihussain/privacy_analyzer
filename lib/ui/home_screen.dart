import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/sensor_event.dart';
import '../services/sensor_monitor_service.dart';
import 'analytics_screen.dart';
import 'log_screen.dart';
import 'permissions_screen.dart';
import 'settings_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _selectedIndex = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<SensorMonitorService>().initialize();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _selectedIndex,
        children: [
          _DashboardTab(onNavigateToLogs: () => setState(() => _selectedIndex = 1)),
          const LogScreen(),
          const PermissionsScreen(),
          const AnalyticsScreen(),
          const SettingsScreen(),
        ],
      ),
      bottomNavigationBar: BottomNavigationBar(
        type: BottomNavigationBarType.fixed,
        currentIndex: _selectedIndex,
        onTap: (index) => setState(() => _selectedIndex = index),
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.dashboard),
            label: 'Dashboard',
          ),
          BottomNavigationBarItem(icon: Icon(Icons.history), label: 'Logs'),
          BottomNavigationBarItem(
            icon: Icon(Icons.security),
            label: 'Permissions',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.analytics),
            label: 'Analytics',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.settings),
            label: 'Settings',
          ),
        ],
      ),
    );
  }
}

class _DashboardTab extends StatelessWidget {
  final VoidCallback onNavigateToLogs;
  
  const _DashboardTab({required this.onNavigateToLogs});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Privacy Analyzer'),
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
      ),
      body: Consumer<SensorMonitorService>(
        builder: (context, service, child) {
          return SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _MonitoringStatusCard(service: service),
                  const SizedBox(height: 16),
                  _SensorStatusGrid(service: service),
                  const SizedBox(height: 16),
                  _RecentActivityCard(service: service, onNavigateToLogs: onNavigateToLogs),
                  const SizedBox(height: 16), // Extra padding at bottom
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _MonitoringStatusCard extends StatelessWidget {
  final SensorMonitorService service;

  const _MonitoringStatusCard({required this.service});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Monitoring Status',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                Icon(
                  service.isMonitoring
                      ? Icons.visibility
                      : Icons.visibility_off,
                  color: service.isMonitoring ? Colors.green : Colors.red,
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              service.isMonitoring
                  ? 'Real-time monitoring is active'
                  : 'Monitoring is stopped',
              style: TextStyle(
                color: service.isMonitoring ? Colors.green : Colors.red,
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () async {
                  if (service.isMonitoring) {
                    await service.stopMonitoring();
                  } else {
                    final success = await service.startMonitoring();
                    if (!success && context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text(
                            'Please grant Usage Access permission in Settings',
                          ),
                        ),
                      );
                    }
                  }
                },
                child: Text(
                  service.isMonitoring ? 'Stop Monitoring' : 'Start Monitoring',
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SensorStatusGrid extends StatelessWidget {
  final SensorMonitorService service;

  const _SensorStatusGrid({required this.service});

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final crossAxisCount = screenWidth > 600 ? 4 : 2; // More columns on tablets

    return LayoutBuilder(
      builder: (context, constraints) {
        return GridView.count(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisCount: crossAxisCount,
          childAspectRatio: screenWidth > 600 ? 1.2 : 1.5,
          crossAxisSpacing: 8,
          mainAxisSpacing: 8,
          children: SensorType.values.map((sensorType) {
            final isActive = service.currentSensorStatus[sensorType] ?? false;
            return Card(
              elevation: 2,
              color: isActive ? Colors.red.shade50 : Colors.green.shade50,
              child: Container(
                padding: const EdgeInsets.all(12.0),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      sensorType.icon,
                      style: TextStyle(fontSize: screenWidth > 600 ? 28 : 24),
                    ),
                    Flexible(
                      child: Text(
                        sensorType.displayName,
                        style: Theme.of(context).textTheme.titleSmall?.copyWith(
                          fontSize: screenWidth > 600 ? 14 : 12,
                        ),
                        textAlign: TextAlign.center,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: isActive
                            ? Colors.red.shade100
                            : Colors.green.shade100,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        isActive ? 'ACTIVE' : 'IDLE',
                        style: TextStyle(
                          color: isActive
                              ? Colors.red.shade800
                              : Colors.green.shade800,
                          fontWeight: FontWeight.bold,
                          fontSize: 10,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          }).toList(),
        );
      },
    );
  }
}

class _RecentActivityCard extends StatelessWidget {
  final SensorMonitorService service;
  final VoidCallback onNavigateToLogs;

  const _RecentActivityCard({
    required this.service,
    required this.onNavigateToLogs,
  });

  @override
  Widget build(BuildContext context) {
    final recentEvents = service.getRecentEvents(hours: 1);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Recent Activity (1h)',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                TextButton(
                  onPressed: onNavigateToLogs,
                  child: const Text('View All'),
                ),
              ],
            ),
            const SizedBox(height: 8),
            if (recentEvents.isEmpty)
              const Text('No recent activity')
            else
              ...recentEvents
                  .take(3)
                  .map(
                    (event) => ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: Text(event.sensorType.icon),
                      title: Text(event.appName),
                      subtitle: Text(
                        '${event.sensorType.displayName} • ${_formatTime(event.timestamp)}',
                      ),
                      trailing: Icon(
                        event.isActive ? Icons.play_arrow : Icons.stop,
                        color: event.isActive ? Colors.red : Colors.grey,
                      ),
                    ),
                  ),
          ],
        ),
      ),
    );
  }

  String _formatTime(DateTime dateTime) {
    final now = DateTime.now();
    final difference = now.difference(dateTime);

    if (difference.inMinutes < 1) {
      return 'Just now';
    } else if (difference.inMinutes < 60) {
      return '${difference.inMinutes}m ago';
    } else {
      return '${difference.inHours}h ago';
    }
  }
}
