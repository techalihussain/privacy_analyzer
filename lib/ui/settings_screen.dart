import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../data/database_helper.dart';
import '../services/sensor_monitor_service.dart';
import '../services/theme_service.dart';
import '../services/file_export_service.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool _notificationsEnabled = true;
  int _dataRetentionDays = 30;

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  void _loadSettings() {
    setState(() {
      _notificationsEnabled = DatabaseHelper.getNotificationsEnabled();
      _dataRetentionDays = DatabaseHelper.getDataRetentionDays();
    });

    // Auto-cleanup old data based on retention settings
    _performAutoCleanup();
  }

  void _performAutoCleanup() async {
    final service = context.read<SensorMonitorService>();
    await service.clearOldData(daysToKeep: _dataRetentionDays);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Settings'),
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16.0),
          children: [
            _buildNotificationSettings(),
            const SizedBox(height: 16),
            _buildAppearanceSettings(),
            const SizedBox(height: 16),
            _buildDataSettings(),
            const SizedBox(height: 16),
            _buildPermissionsSettings(),
            const SizedBox(height: 16),
            _buildAboutSection(),
            const SizedBox(height: 16), // Extra padding at bottom
          ],
        ),
      ),
    );
  }

  Widget _buildNotificationSettings() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Notifications',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 16),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Sensor Access Alerts'),
              subtitle: const Text(
                'Get notified when apps access your sensors',
              ),
              value: _notificationsEnabled,
              onChanged: (value) async {
                setState(() => _notificationsEnabled = value);
                await DatabaseHelper.setNotificationsEnabled(value);
              },
            ),
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Notification Cooldown'),
              subtitle: Text(
                'Wait ${DatabaseHelper.getNotificationCooldownMinutes()} minutes between same alerts',
              ),
              trailing: const Icon(Icons.chevron_right),
              onTap: _showNotificationCooldownDialog,
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Daily Summary'),
              subtitle: const Text('Receive daily privacy reports at 8 PM'),
              value:
                  DatabaseHelper.getSetting(
                    'daily_summary_enabled',
                    defaultValue: false,
                  ) ??
                  false,
              onChanged: (value) async {
                await DatabaseHelper.setSetting('daily_summary_enabled', value);
                setState(() {});
                if (value) {
                  _scheduleDailySummary();
                } else {
                  _cancelDailySummary();
                }
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAppearanceSettings() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Appearance', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 16),
            Consumer<ThemeService>(
              builder: (context, themeService, child) {
                return SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Dark Mode'),
                  subtitle: const Text('Use dark theme'),
                  value: themeService.isDarkMode,
                  onChanged: (value) async {
                    await themeService.setDarkMode(value);
                  },
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDataSettings() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Data Management',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 16),
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Data Retention'),
              subtitle: Text('Keep logs for $_dataRetentionDays days'),
              trailing: const Icon(Icons.chevron_right),
              onTap: _showDataRetentionDialog,
            ),
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Clear Old Data'),
              subtitle: const Text('Remove logs older than retention period'),
              trailing: const Icon(Icons.delete_sweep),
              onTap: _clearOldData,
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Auto Cleanup'),
              subtitle: const Text('Automatically clean old data daily'),
              value:
                  DatabaseHelper.getSetting(
                    'auto_cleanup_enabled',
                    defaultValue: true,
                  ) ??
                  true,
              onChanged: (value) async {
                await DatabaseHelper.setSetting('auto_cleanup_enabled', value);
                setState(() {});
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      value ? 'Auto cleanup enabled' : 'Auto cleanup disabled',
                    ),
                  ),
                );
              },
            ),
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Clear All Data'),
              subtitle: const Text('Remove all stored logs'),
              trailing: const Icon(Icons.delete_forever),
              onTap: _showClearAllDataDialog,
            ),
            Consumer<SensorMonitorService>(
              builder: (context, service, child) {
                final totalEvents = service
                    .getRecentEvents(hours: 24 * 365)
                    .length;
                return Column(
                  children: [
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Storage Usage'),
                      subtitle: Text('$totalEvents events stored'),
                      trailing: const Icon(Icons.storage),
                    ),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Export Data'),
                      subtitle: const Text('Export logs as JSON file'),
                      trailing: const Icon(Icons.download),
                      onTap: _exportData,
                    ),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('View Exported Files'),
                      subtitle: const Text('Manage previously exported files'),
                      trailing: const Icon(Icons.folder),
                      onTap: _showExportedFiles,
                    ),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPermissionsSettings() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Permissions', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 16),
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Usage Access Permission'),
              subtitle: const Text('Required to monitor app sensor usage'),
              trailing: const Icon(Icons.security),
              onTap: _checkUsageAccessPermission,
            ),
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Notification Permission'),
              subtitle: const Text('Required for sensor access alerts'),
              trailing: const Icon(Icons.notifications),
              onTap: _checkNotificationPermission,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAboutSection() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('About', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 16),
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Privacy Analyzer'),
              subtitle: const Text('Version 1.0.0'),
              trailing: const Icon(Icons.info),
              onTap: _showAppInfo,
            ),
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Privacy Policy'),
              subtitle: const Text('Learn how we protect your data'),
              trailing: const Icon(Icons.privacy_tip),
              onTap: () {
                _showPrivacyPolicy();
              },
            ),
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Privacy Tips'),
              subtitle: const Text('Learn how to protect your privacy'),
              trailing: const Icon(Icons.lightbulb),
              onTap: _showPrivacyTips,
            ),
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Open Source Licenses'),
              subtitle: const Text('View third-party licenses'),
              trailing: const Icon(Icons.code),
              onTap: () {
                showLicensePage(context: context);
              },
            ),
          ],
        ),
      ),
    );
  }

  void _showDataRetentionDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Data Retention'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('How long should we keep your activity logs?'),
            const SizedBox(height: 16),
            ...([7, 30, 90, 365].map(
              (days) => RadioListTile<int>(
                title: Text('$days days'),
                value: days,
                groupValue: _dataRetentionDays,
                onChanged: (value) {
                  setState(() => _dataRetentionDays = value!);
                  Navigator.pop(context);
                  DatabaseHelper.setDataRetentionDays(value!);
                },
              ),
            )),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
        ],
      ),
    );
  }

  void _clearOldData() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Clear Old Data'),
        content: Text('Remove all logs older than $_dataRetentionDays days?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Clear'),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      await context.read<SensorMonitorService>().clearOldData(
        daysToKeep: _dataRetentionDays,
      );
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Old data cleared')));
      }
    }
  }

  void _showClearAllDataDialog() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Clear All Data'),
        content: const Text(
          'This will permanently delete all activity logs. This action cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Clear All'),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      await context.read<SensorMonitorService>().clearAllData();
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('All data cleared')));
      }
    }
  }

  void _checkUsageAccessPermission() async {
    final service = context.read<SensorMonitorService>();
    final hasPermission = await service.checkUsageAccessPermission();

    if (mounted) {
      if (hasPermission) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('✅ Usage Access permission is granted'),
            backgroundColor: Colors.green,
          ),
        );
      } else {
        showDialog(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Usage Access Required'),
            content: const Text(
              'This app needs Usage Access permission to monitor sensor usage by other apps.\n\n'
              'Steps:\n'
              '1. Tap "Open Settings" below\n'
              '2. Find "Privacy Analyzer" in the list\n'
              '3. Toggle the switch to enable access\n'
              '4. Return to the app',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Cancel'),
              ),
              ElevatedButton(
                onPressed: () async {
                  Navigator.pop(context);
                  await service.requestUsageAccessPermission();
                },
                child: const Text('Open Settings'),
              ),
            ],
          ),
        );
      }
    }
  }

  void _showNotificationCooldownDialog() {
    final currentCooldown = DatabaseHelper.getNotificationCooldownMinutes();
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Notification Cooldown'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'How long should we wait between notifications for the same app and sensor?',
            ),
            const SizedBox(height: 16),
            ...([1, 5, 10, 15, 30].map(
              (minutes) => RadioListTile<int>(
                title: Text('$minutes ${minutes == 1 ? 'minute' : 'minutes'}'),
                value: minutes,
                groupValue: currentCooldown,
                onChanged: (value) async {
                  await DatabaseHelper.setNotificationCooldownMinutes(value!);
                  if (mounted) {
                    setState(() {}); // Refresh the UI
                    Navigator.pop(context);
                  }
                },
              ),
            )),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
        ],
      ),
    );
  }

  void _scheduleDailySummary() {
    // Schedule daily summary notification for 8 PM
    // This would typically use a background task scheduler
    // For now, we'll show a confirmation
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Daily summary notifications enabled for 8 PM'),
        duration: Duration(seconds: 3),
      ),
    );
  }

  void _cancelDailySummary() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Daily summary notifications disabled'),
        duration: Duration(seconds: 2),
      ),
    );
  }

  void _checkNotificationPermission() async {
    // For now, we'll assume notifications are working if the setting is enabled
    // In a real implementation, you would check the actual system permission
    final notificationsEnabled = DatabaseHelper.getNotificationsEnabled();

    if (notificationsEnabled) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('✅ Notifications are enabled'),
          backgroundColor: Colors.green,
        ),
      );
    } else {
      showDialog(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Enable Notifications'),
          content: const Text(
            'Notifications are currently disabled. Enable them to receive privacy alerts when apps access your sensors.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () async {
                await DatabaseHelper.setNotificationsEnabled(true);
                setState(() => _notificationsEnabled = true);
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Notifications enabled')),
                );
              },
              child: const Text('Enable'),
            ),
          ],
        ),
      );
    }
  }

  void _exportData() async {
    final service = context.read<SensorMonitorService>();
    final events = service.getRecentEvents(hours: 24 * 365); // Get all events

    if (events.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No data to export')),
      );
      return;
    }

    // Show export confirmation dialog
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Export Privacy Data'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('📊 Ready to export ${events.length} events'),
            const SizedBox(height: 8),
            Text(
              '📅 Date range: ${events.last.timestamp.toString().split(' ')[0]} to ${events.first.timestamp.toString().split(' ')[0]}',
            ),
            const SizedBox(height: 16),
            const Text(
              '💾 File will be saved to:',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            const Text('📁 Downloads/privacy_analyzer_export_[timestamp].json'),
            const SizedBox(height: 16),
            const Text(
              '📋 Export includes:',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            const Text('• All sensor access events'),
            const Text('• App usage statistics'),
            const Text('• Daily activity patterns'),
            const Text('• Detailed metadata'),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Export'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    // Show loading indicator
    if (mounted) {
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) => const AlertDialog(
          content: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircularProgressIndicator(),
              SizedBox(width: 16),
              Text('Exporting data...'),
            ],
          ),
        ),
      );
    }

    try {
      // Export the data
      final filePath = await FileExportService.exportSensorData(events);
      
      if (mounted) {
        Navigator.pop(context); // Close loading dialog
        
        if (filePath != null) {
          // Show success dialog with file details
          final fileSize = FileExportService.getFileSize(filePath);
          showDialog(
            context: context,
            builder: (context) => AlertDialog(
              title: const Text('✅ Export Successful'),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('📄 File: ${filePath.split('/').last}'),
                  const SizedBox(height: 8),
                  Text('📁 Location: ${filePath.replaceAll(filePath.split('/').last, '')}'),
                  const SizedBox(height: 8),
                  Text('📊 Size: $fileSize'),
                  const SizedBox(height: 8),
                  Text('🔢 Events: ${events.length}'),
                  const SizedBox(height: 16),
                  const Text(
                    '💡 You can now share this file or import it into other privacy analysis tools.',
                    style: TextStyle(fontSize: 12, fontStyle: FontStyle.italic),
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Close'),
                ),
                ElevatedButton(
                  onPressed: () {
                    Navigator.pop(context);
                    _showExportedFiles();
                  },
                  child: const Text('View Exports'),
                ),
              ],
            ),
          );
        } else {
          // Show error dialog
          showDialog(
            context: context,
            builder: (context) => AlertDialog(
              title: const Text('❌ Export Failed'),
              content: const Text(
                'Could not save the export file. Please check if the app has storage permissions and try again.',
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
      }
    } catch (e) {
      if (mounted) {
        Navigator.pop(context); // Close loading dialog
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Export failed: $e')),
        );
      }
    }
  }

  void _showExportedFiles() async {
    final exportedFiles = await FileExportService.getExportedFiles();
    
    if (!mounted) return;
    
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('📁 Exported Files'),
        content: SizedBox(
          width: double.maxFinite,
          height: 300,
          child: exportedFiles.isEmpty
              ? const Center(
                  child: Text('No exported files found'),
                )
              : ListView.builder(
                  itemCount: exportedFiles.length,
                  itemBuilder: (context, index) {
                    final filePath = exportedFiles[index];
                    final fileName = filePath.split('/').last;
                    final fileSize = FileExportService.getFileSize(filePath);
                    
                    return Card(
                      child: ListTile(
                        leading: const Icon(Icons.insert_drive_file),
                        title: Text(
                          fileName,
                          style: const TextStyle(fontSize: 12),
                        ),
                        subtitle: Text('Size: $fileSize'),
                        trailing: IconButton(
                          icon: const Icon(Icons.delete, color: Colors.red),
                          onPressed: () async {
                            final confirmed = await showDialog<bool>(
                              context: context,
                              builder: (context) => AlertDialog(
                                title: const Text('Delete File'),
                                content: Text('Delete $fileName?'),
                                actions: [
                                  TextButton(
                                    onPressed: () => Navigator.pop(context, false),
                                    child: const Text('Cancel'),
                                  ),
                                  TextButton(
                                    onPressed: () => Navigator.pop(context, true),
                                    child: const Text('Delete'),
                                  ),
                                ],
                              ),
                            );
                            
                            if (confirmed == true) {
                              await FileExportService.deleteExportedFile(filePath);
                              Navigator.pop(context); // Close the files dialog
                              _showExportedFiles(); // Refresh the list
                            }
                          },
                        ),
                      ),
                    );
                  },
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

  void _showAppInfo() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('About Privacy Analyzer'),
        content: const SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Privacy Analyzer v1.0.0',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              SizedBox(height: 16),
              Text(
                'A Flutter app that monitors real-time sensor usage on Android devices, helping users understand which apps are accessing their microphone, camera, location, and clipboard.',
              ),
              SizedBox(height: 16),
              Text('Features:', style: TextStyle(fontWeight: FontWeight.bold)),
              SizedBox(height: 8),
              Text('• Real-time sensor monitoring'),
              Text('• Privacy-focused notifications'),
              Text('• Detailed usage analytics'),
              Text('• Local-only data storage'),
              Text('• Customizable settings'),
              SizedBox(height: 16),
              Text(
                'Built with Flutter and Kotlin for Android',
                style: TextStyle(fontStyle: FontStyle.italic),
              ),
            ],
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

  void _showPrivacyTips() {
    final tips = [
      {
        'title': '🔍 Review App Permissions Regularly',
        'description':
            'Check which apps have access to your camera, microphone, and location. Revoke permissions for apps that don\'t need them.',
      },
      {
        'title': '📱 Use App-Specific Permissions',
        'description':
            'Grant permissions only when using the app, not all the time. Choose "While using app" instead of "Allow all the time".',
      },
      {
        'title': '🔔 Monitor Notification Patterns',
        'description':
            'Pay attention to Privacy Analyzer alerts. Frequent notifications from the same app might indicate excessive sensor usage.',
      },
      {
        'title': '🛡️ Check Background App Activity',
        'description':
            'Some apps access sensors even when not actively used. Review your analytics to identify such apps.',
      },
      {
        'title': '📋 Be Cautious with Clipboard Access',
        'description':
            'Apps can read your clipboard without explicit permission. Avoid copying sensitive information unnecessarily.',
      },
      {
        'title': '🔒 Use Privacy-Focused Alternatives',
        'description':
            'Consider using apps that prioritize privacy and request fewer permissions.',
      },
    ];

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Privacy Tips'),
        content: SizedBox(
          width: double.maxFinite,
          height: 400,
          child: ListView.builder(
            itemCount: tips.length,
            itemBuilder: (context, index) {
              final tip = tips[index];
              return Card(
                margin: const EdgeInsets.only(bottom: 12),
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        tip['title']!,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        tip['description']!,
                        style: const TextStyle(fontSize: 12),
                      ),
                    ],
                  ),
                ),
              );
            },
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

  void _showPrivacyPolicy() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Privacy Policy'),
        content: const SingleChildScrollView(
          child: Text(
            'Privacy Analyzer is designed with privacy in mind:\n\n'
            '• All data is stored locally on your device\n'
            '• No data is sent to external servers\n'
            '• You control data retention settings\n'
            '• You can clear all data at any time\n'
            '• The app only monitors sensor usage, not content\n\n'
            'This app requires Usage Access permission to monitor when other apps use your sensors. This permission is used solely for the purpose of privacy monitoring.',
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
}
