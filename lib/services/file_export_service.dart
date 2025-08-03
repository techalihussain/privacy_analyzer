import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:intl/intl.dart';
import '../models/sensor_event.dart';

class FileExportService {
  static Future<String?> exportSensorData(List<SensorEvent> events) async {
    try {
      if (events.isEmpty) {
        return null;
      }

      // Get the Downloads directory (or Documents if Downloads is not available)
      Directory? directory;
      if (Platform.isAndroid) {
        directory = await getExternalStorageDirectory();
        if (directory != null) {
          // Navigate to Downloads folder
          final downloadPath = '/storage/emulated/0/Download';
          directory = Directory(downloadPath);
          if (!await directory.exists()) {
            // Fallback to app's external directory
            directory = await getExternalStorageDirectory();
          }
        }
      } else {
        directory = await getApplicationDocumentsDirectory();
      }

      if (directory == null) {
        throw Exception('Could not access storage directory');
      }

      // Create filename with timestamp
      final timestamp = DateFormat('yyyy-MM-dd_HH-mm-ss').format(DateTime.now());
      final filename = 'privacy_analyzer_export_$timestamp.json';
      final file = File('${directory.path}/$filename');

      // Prepare export data
      final exportData = {
        'export_info': {
          'app_name': 'Privacy Analyzer',
          'app_version': '1.0.0',
          'export_date': DateTime.now().toIso8601String(),
          'total_events': events.length,
          'date_range': {
            'from': events.isNotEmpty ? events.last.timestamp.toIso8601String() : null,
            'to': events.isNotEmpty ? events.first.timestamp.toIso8601String() : null,
          },
        },
        'statistics': _generateStatistics(events),
        'events': events.map((event) => {
          'id': event.key, // Hive key if available
          'app_name': event.appName,
          'package_name': event.packageName,
          'sensor_type': event.sensorType.name,
          'sensor_display_name': event.sensorType.displayName,
          'timestamp': event.timestamp.toIso8601String(),
          'is_active': event.isActive,
          'duration_ms': event.duration,
          'formatted_duration': _formatDuration(event.duration),
        }).toList(),
      };

      // Write to file
      final jsonString = const JsonEncoder.withIndent('  ').convert(exportData);
      await file.writeAsString(jsonString);

      return file.path;
    } catch (e) {
      debugPrint('Error exporting data: $e');
      return null;
    }
  }

  static Map<String, dynamic> _generateStatistics(List<SensorEvent> events) {
    final appCounts = <String, int>{};
    final sensorCounts = <SensorType, int>{};
    final dailyCounts = <String, int>{};
    
    for (final event in events) {
      // App usage counts
      appCounts[event.appName] = (appCounts[event.appName] ?? 0) + 1;
      
      // Sensor usage counts
      sensorCounts[event.sensorType] = (sensorCounts[event.sensorType] ?? 0) + 1;
      
      // Daily usage counts
      final dateKey = DateFormat('yyyy-MM-dd').format(event.timestamp);
      dailyCounts[dateKey] = (dailyCounts[dateKey] ?? 0) + 1;
    }

    // Sort and get top items
    final sortedApps = appCounts.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final sortedSensors = sensorCounts.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    return {
      'total_events': events.length,
      'unique_apps': appCounts.length,
      'date_range_days': _calculateDateRangeDays(events),
      'top_apps': sortedApps.take(10).map((e) => {
        'app_name': e.key,
        'event_count': e.value,
      }).toList(),
      'sensor_usage': sortedSensors.map((e) => {
        'sensor_type': e.key.name,
        'sensor_display_name': e.key.displayName,
        'event_count': e.value,
        'percentage': ((e.value / events.length) * 100).toStringAsFixed(1),
      }).toList(),
      'daily_activity': dailyCounts.entries.map((e) => {
        'date': e.key,
        'event_count': e.value,
      }).toList()
        ..sort((a, b) => (a['date'] as String).compareTo(b['date'] as String)),
      'most_active_day': dailyCounts.entries.isNotEmpty 
        ? dailyCounts.entries.reduce((a, b) => a.value > b.value ? a : b).key
        : null,
      'average_events_per_day': events.isNotEmpty 
        ? (events.length / _calculateDateRangeDays(events)).toStringAsFixed(1)
        : '0',
    };
  }

  static int _calculateDateRangeDays(List<SensorEvent> events) {
    if (events.isEmpty) return 0;
    
    final sortedEvents = events.toList()
      ..sort((a, b) => a.timestamp.compareTo(b.timestamp));
    
    final firstDate = sortedEvents.first.timestamp;
    final lastDate = sortedEvents.last.timestamp;
    
    return lastDate.difference(firstDate).inDays + 1;
  }

  static String _formatDuration(int milliseconds) {
    if (milliseconds <= 0) return '0s';
    
    final duration = Duration(milliseconds: milliseconds);
    if (duration.inHours > 0) {
      return '${duration.inHours}h ${duration.inMinutes % 60}m ${duration.inSeconds % 60}s';
    } else if (duration.inMinutes > 0) {
      return '${duration.inMinutes}m ${duration.inSeconds % 60}s';
    } else {
      return '${duration.inSeconds}s';
    }
  }

  static Future<List<String>> getExportedFiles() async {
    try {
      Directory? directory;
      if (Platform.isAndroid) {
        final downloadPath = '/storage/emulated/0/Download';
        directory = Directory(downloadPath);
        if (!await directory.exists()) {
          directory = await getExternalStorageDirectory();
        }
      } else {
        directory = await getApplicationDocumentsDirectory();
      }

      if (directory == null) return [];

      final files = await directory.list().toList();
      return files
          .where((file) => file is File && file.path.contains('privacy_analyzer_export_'))
          .map((file) => file.path)
          .toList();
    } catch (e) {
      debugPrint('Error getting exported files: $e');
      return [];
    }
  }

  static Future<bool> deleteExportedFile(String filePath) async {
    try {
      final file = File(filePath);
      if (await file.exists()) {
        await file.delete();
        return true;
      }
      return false;
    } catch (e) {
      debugPrint('Error deleting file: $e');
      return false;
    }
  }

  static String getFileSize(String filePath) {
    try {
      final file = File(filePath);
      final bytes = file.lengthSync();
      if (bytes < 1024) {
        return '${bytes}B';
      } else if (bytes < 1024 * 1024) {
        return '${(bytes / 1024).toStringAsFixed(1)}KB';
      } else {
        return '${(bytes / (1024 * 1024)).toStringAsFixed(1)}MB';
      }
    } catch (e) {
      return 'Unknown';
    }
  }
}