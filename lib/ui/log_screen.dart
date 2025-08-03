import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../models/sensor_event.dart';
import '../services/sensor_monitor_service.dart';

class LogScreen extends StatefulWidget {
  const LogScreen({super.key});

  @override
  State<LogScreen> createState() => _LogScreenState();
}

class _LogScreenState extends State<LogScreen> {
  SensorType? _selectedSensorFilter;
  String? _selectedAppFilter;
  final DateFormat _dateFormat = DateFormat('MMM dd, HH:mm:ss');

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Activity Logs'),
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
        actions: [
          IconButton(
            icon: const Icon(Icons.filter_list),
            onPressed: _showFilterDialog,
          ),
          IconButton(
            icon: const Icon(Icons.clear_all),
            onPressed: _showClearDialog,
          ),
        ],
      ),
      body: Consumer<SensorMonitorService>(
        builder: (context, service, child) {
          List<SensorEvent> events = service.getRecentEvents(
            hours: 24 * 7,
          ); // Last week

          // Apply filters
          if (_selectedSensorFilter != null) {
            events = events
                .where((e) => e.sensorType == _selectedSensorFilter)
                .toList();
          }
          if (_selectedAppFilter != null) {
            events = events
                .where((e) => e.packageName == _selectedAppFilter)
                .toList();
          }

          // Sort by timestamp (newest first)
          events.sort((a, b) => b.timestamp.compareTo(a.timestamp));

          return Column(
            children: [
              if (_selectedSensorFilter != null || _selectedAppFilter != null)
                _buildFilterChips(),
              Expanded(
                child: events.isEmpty
                    ? const Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.history, size: 64, color: Colors.grey),
                            SizedBox(height: 16),
                            Text('No activity logs found'),
                            Text('Start monitoring to see sensor usage'),
                          ],
                        ),
                      )
                    : ListView.builder(
                        itemCount: events.length,
                        itemBuilder: (context, index) {
                          final event = events[index];
                          return _EventListTile(
                            event: event,
                            dateFormat: _dateFormat,
                          );
                        },
                      ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildFilterChips() {
    return Container(
      padding: const EdgeInsets.all(8.0),
      child: Wrap(
        spacing: 8.0,
        children: [
          if (_selectedSensorFilter != null)
            FilterChip(
              label: Text(_selectedSensorFilter!.displayName),
              onSelected: (bool selected) {
                if (!selected) {
                  setState(() => _selectedSensorFilter = null);
                }
              },
              selected: true,
              onDeleted: () => setState(() => _selectedSensorFilter = null),
            ),
          if (_selectedAppFilter != null)
            FilterChip(
              label: Text(_selectedAppFilter!),
              onSelected: (bool selected) {
                if (!selected) {
                  setState(() => _selectedAppFilter = null);
                }
              },
              selected: true,
              onDeleted: () => setState(() => _selectedAppFilter = null),
            ),
        ],
      ),
    );
  }

  void _showFilterDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Filter Logs'),
        content: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: MediaQuery.of(context).size.width * 0.9,
            maxHeight: MediaQuery.of(context).size.height * 0.6,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Filter by Sensor:'),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8.0,
                  runSpacing: 4.0,
                  children: [
                    FilterChip(
                      label: const Text('All'),
                      selected: _selectedSensorFilter == null,
                      onSelected: (_) =>
                          setState(() => _selectedSensorFilter = null),
                    ),
                    ...SensorType.values.map(
                      (sensor) => FilterChip(
                        label: Text(sensor.displayName),
                        selected: _selectedSensorFilter == sensor,
                        onSelected: (_) =>
                            setState(() => _selectedSensorFilter = sensor),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                const Text('Filter by App:'),
                const SizedBox(height: 8),
                Consumer<SensorMonitorService>(
                  builder: (context, service, child) {
                    final apps = service.appsWithPermissions
                        .map((app) => app.packageName)
                        .toSet()
                        .toList();

                    return Wrap(
                      spacing: 8.0,
                      runSpacing: 4.0,
                      children: [
                        FilterChip(
                          label: const Text('All'),
                          selected: _selectedAppFilter == null,
                          onSelected: (_) =>
                              setState(() => _selectedAppFilter = null),
                        ),
                        ...apps
                            .take(8) // Show more apps on larger screens
                            .map(
                              (app) => FilterChip(
                                label: Text(
                                  app.split('.').last,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                selected: _selectedAppFilter == app,
                                onSelected: (_) =>
                                    setState(() => _selectedAppFilter = app),
                              ),
                            ),
                      ],
                    );
                  },
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  void _showClearDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Clear Logs'),
        content: const Text(
          'Are you sure you want to clear all activity logs? This action cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              context.read<SensorMonitorService>().clearAllData();
              Navigator.pop(context);
              ScaffoldMessenger.of(
                context,
              ).showSnackBar(const SnackBar(content: Text('All logs cleared')));
            },
            child: const Text('Clear'),
          ),
        ],
      ),
    );
  }
}

class _EventListTile extends StatelessWidget {
  final SensorEvent event;
  final DateFormat dateFormat;

  const _EventListTile({required this.event, required this.dateFormat});

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final isWide = screenWidth > 600;

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      child: ListTile(
        contentPadding: EdgeInsets.symmetric(
          horizontal: isWide ? 20 : 16,
          vertical: isWide ? 12 : 8,
        ),
        leading: CircleAvatar(
          radius: isWide ? 24 : 20,
          backgroundColor: event.isActive
              ? Colors.red.shade100
              : Colors.green.shade100,
          child: Text(
            event.sensorType.icon,
            style: TextStyle(fontSize: isWide ? 20 : 16),
          ),
        ),
        title: Text(
          event.appName,
          style: TextStyle(
            fontSize: isWide ? 16 : 14,
            fontWeight: FontWeight.w500,
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${event.sensorType.displayName} • ${dateFormat.format(event.timestamp)}',
              style: TextStyle(fontSize: isWide ? 14 : 12),
            ),
            if (event.duration > 0)
              Text(
                'Duration: ${_formatDuration(event.duration)}',
                style: Theme.of(
                  context,
                ).textTheme.bodySmall?.copyWith(fontSize: isWide ? 12 : 10),
              ),
          ],
        ),
        trailing: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: event.isActive ? Colors.red.shade50 : Colors.grey.shade50,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: event.isActive
                  ? Colors.red.shade200
                  : Colors.grey.shade200,
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                event.isActive ? Icons.play_arrow : Icons.stop,
                color: event.isActive ? Colors.red : Colors.grey,
                size: isWide ? 20 : 16,
              ),
              Text(
                event.isActive ? 'ACTIVE' : 'STOPPED',
                style: TextStyle(
                  fontSize: isWide ? 10 : 8,
                  color: event.isActive ? Colors.red : Colors.grey,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ),
        onTap: () => _showEventDetails(context),
      ),
    );
  }

  void _showEventDetails(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('${event.sensorType.displayName} Access'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _DetailRow('App Name', event.appName),
            _DetailRow('Package', event.packageName),
            _DetailRow('Sensor', event.sensorType.displayName),
            _DetailRow('Status', event.isActive ? 'Active' : 'Stopped'),
            _DetailRow('Time', dateFormat.format(event.timestamp)),
            if (event.duration > 0)
              _DetailRow('Duration', _formatDuration(event.duration)),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  String _formatDuration(int milliseconds) {
    final duration = Duration(milliseconds: milliseconds);
    if (duration.inHours > 0) {
      return '${duration.inHours}h ${duration.inMinutes % 60}m';
    } else if (duration.inMinutes > 0) {
      return '${duration.inMinutes}m ${duration.inSeconds % 60}s';
    } else {
      return '${duration.inSeconds}s';
    }
  }
}

class _DetailRow extends StatelessWidget {
  final String label;
  final String value;

  const _DetailRow(this.label, this.value);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 80,
            child: Text(
              '$label:',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
          Expanded(child: Text(value)),
        ],
      ),
    );
  }
}
