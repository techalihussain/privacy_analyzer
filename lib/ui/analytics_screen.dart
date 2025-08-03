import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:fl_chart/fl_chart.dart';
import '../models/sensor_event.dart';
import '../services/sensor_monitor_service.dart';

class AnalyticsScreen extends StatefulWidget {
  const AnalyticsScreen({super.key});

  @override
  State<AnalyticsScreen> createState() => _AnalyticsScreenState();
}

class _AnalyticsScreenState extends State<AnalyticsScreen> {
  int _selectedDays = 7;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Analytics'),
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
        actions: [
          PopupMenuButton<int>(
            onSelected: (days) => setState(() => _selectedDays = days),
            itemBuilder: (context) => [
              const PopupMenuItem(value: 1, child: Text('Last 24 hours')),
              const PopupMenuItem(value: 7, child: Text('Last 7 days')),
              const PopupMenuItem(value: 30, child: Text('Last 30 days')),
            ],
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Text('${_selectedDays}d'),
            ),
          ),
        ],
      ),
      body: Consumer<SensorMonitorService>(
        builder: (context, service, child) {
          final sensorStats = service.getSensorUsageStats(days: _selectedDays);
          final appStats = service.getTopAppsUsage(days: _selectedDays);

          return SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _StatsOverview(
                    sensorStats: sensorStats,
                    appStats: appStats,
                    days: _selectedDays,
                  ),
                  const SizedBox(height: 24),
                  _SensorUsageChart(sensorStats: sensorStats),
                  const SizedBox(height: 24),
                  _TopAppsChart(appStats: appStats),
                  const SizedBox(height: 24),
                  _DetailedStats(
                    sensorStats: sensorStats,
                    appStats: appStats,
                  ),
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

class _StatsOverview extends StatelessWidget {
  final Map<SensorType, int> sensorStats;
  final Map<String, int> appStats;
  final int days;

  const _StatsOverview({
    required this.sensorStats,
    required this.appStats,
    required this.days,
  });

  @override
  Widget build(BuildContext context) {
    final totalEvents = sensorStats.values.fold(0, (sum, count) => sum + count);
    final totalApps = appStats.length;
    final avgPerDay = totalEvents / days;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Overview (Last $days days)',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 16),
            LayoutBuilder(
              builder: (context, constraints) {
                final isWide = constraints.maxWidth > 600;
                if (isWide) {
                  return Row(
                    children: [
                      Expanded(
                        child: _OverviewItem(
                          title: 'Total Events',
                          value: totalEvents.toString(),
                          icon: Icons.event,
                        ),
                      ),
                      Expanded(
                        child: _OverviewItem(
                          title: 'Active Apps',
                          value: totalApps.toString(),
                          icon: Icons.apps,
                        ),
                      ),
                      Expanded(
                        child: _OverviewItem(
                          title: 'Avg/Day',
                          value: avgPerDay.toStringAsFixed(1),
                          icon: Icons.trending_up,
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
                            child: _OverviewItem(
                              title: 'Total Events',
                              value: totalEvents.toString(),
                              icon: Icons.event,
                            ),
                          ),
                          Expanded(
                            child: _OverviewItem(
                              title: 'Active Apps',
                              value: totalApps.toString(),
                              icon: Icons.apps,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      _OverviewItem(
                        title: 'Avg/Day',
                        value: avgPerDay.toStringAsFixed(1),
                        icon: Icons.trending_up,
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

class _OverviewItem extends StatelessWidget {
  final String title;
  final String value;
  final IconData icon;

  const _OverviewItem({
    required this.title,
    required this.value,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Icon(icon, size: 32, color: Theme.of(context).primaryColor),
        const SizedBox(height: 8),
        Text(
          value,
          style: Theme.of(context).textTheme.headlineSmall?.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),
        Text(
          title,
          style: Theme.of(context).textTheme.bodySmall,
          textAlign: TextAlign.center,
        ),
      ],
    );
  }
}

class _SensorUsageChart extends StatelessWidget {
  final Map<SensorType, int> sensorStats;

  const _SensorUsageChart({required this.sensorStats});

  @override
  Widget build(BuildContext context) {
    if (sensorStats.isEmpty || sensorStats.values.every((count) => count == 0)) {
      return const Card(
        child: Padding(
          padding: EdgeInsets.all(16.0),
          child: Center(
            child: Text('No sensor usage data available'),
          ),
        ),
      );
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Sensor Usage Distribution',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 16),
            SizedBox(
              height: 200,
              child: PieChart(
                PieChartData(
                  sections: _createSensorSections(),
                  centerSpaceRadius: 40,
                  sectionsSpace: 2,
                ),
              ),
            ),
            const SizedBox(height: 16),
            _buildSensorLegend(),
          ],
        ),
      ),
    );
  }

  List<PieChartSectionData> _createSensorSections() {
    final total = sensorStats.values.fold(0, (sum, count) => sum + count);
    if (total == 0) return [];

    final colors = [
      Colors.blue,
      Colors.red,
      Colors.green,
      Colors.orange,
    ];

    return SensorType.values.asMap().entries.map((entry) {
      final index = entry.key;
      final sensorType = entry.value;
      final count = sensorStats[sensorType] ?? 0;
      final percentage = (count / total) * 100;

      return PieChartSectionData(
        value: count.toDouble(),
        title: '${percentage.toStringAsFixed(1)}%',
        color: colors[index % colors.length],
        radius: 60,
        titleStyle: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.bold,
          color: Colors.white,
        ),
      );
    }).where((section) => section.value > 0).toList();
  }

  Widget _buildSensorLegend() {
    final colors = [Colors.blue, Colors.red, Colors.green, Colors.orange];

    return Wrap(
      spacing: 16.0,
      runSpacing: 8.0,
      children: SensorType.values.asMap().entries.map((entry) {
        final index = entry.key;
        final sensorType = entry.value;
        final count = sensorStats[sensorType] ?? 0;

        return Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 12,
              height: 12,
              decoration: BoxDecoration(
                color: colors[index % colors.length],
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 4),
            Text('${sensorType.displayName} ($count)'),
          ],
        );
      }).toList(),
    );
  }
}

class _TopAppsChart extends StatelessWidget {
  final Map<String, int> appStats;

  const _TopAppsChart({required this.appStats});

  @override
  Widget build(BuildContext context) {
    if (appStats.isEmpty) {
      return const Card(
        child: Padding(
          padding: EdgeInsets.all(16.0),
          child: Center(
            child: Text('No app usage data available'),
          ),
        ),
      );
    }

    final sortedApps = appStats.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final topApps = sortedApps.take(5).toList();

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Top Apps by Usage',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 16),
            SizedBox(
              height: 200,
              child: BarChart(
                BarChartData(
                  alignment: BarChartAlignment.spaceAround,
                  maxY: topApps.isNotEmpty ? topApps.first.value.toDouble() * 1.2 : 10,
                  barTouchData: BarTouchData(enabled: false),
                  titlesData: FlTitlesData(
                    show: true,
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        getTitlesWidget: (value, meta) {
                          final index = value.toInt();
                          if (index >= 0 && index < topApps.length) {
                            final appName = topApps[index].key;
                            return Padding(
                              padding: const EdgeInsets.only(top: 8.0),
                              child: Text(
                                appName.length > 8 ? '${appName.substring(0, 8)}...' : appName,
                                style: const TextStyle(fontSize: 10),
                              ),
                            );
                          }
                          return const Text('');
                        },
                      ),
                    ),
                    leftTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 40,
                        getTitlesWidget: (value, meta) {
                          return Text(
                            value.toInt().toString(),
                            style: const TextStyle(fontSize: 10),
                          );
                        },
                      ),
                    ),
                    topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                    rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  ),
                  borderData: FlBorderData(show: false),
                  barGroups: topApps.asMap().entries.map((entry) {
                    final index = entry.key;
                    final count = entry.value.value;
                    return BarChartGroupData(
                      x: index,
                      barRods: [
                        BarChartRodData(
                          toY: count.toDouble(),
                          color: Theme.of(context).primaryColor,
                          width: 20,
                          borderRadius: const BorderRadius.vertical(top: Radius.circular(4)),
                        ),
                      ],
                    );
                  }).toList(),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DetailedStats extends StatelessWidget {
  final Map<SensorType, int> sensorStats;
  final Map<String, int> appStats;

  const _DetailedStats({
    required this.sensorStats,
    required this.appStats,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Detailed Statistics',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 16),
            ...sensorStats.entries.map((entry) {
              return ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Text(entry.key.icon, style: const TextStyle(fontSize: 24)),
                title: Text(entry.key.displayName),
                trailing: Text(
                  '${entry.value} events',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
              );
            }),
          ],
        ),
      ),
    );
  }
}