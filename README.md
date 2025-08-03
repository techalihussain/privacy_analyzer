# Privacy Analyzer 🔍

A Flutter app that monitors real-time sensor usage on Android devices, helping users understand which apps are accessing their microphone, camera, location, and clipboard.

## Features ✨

### 🔴 Real-Time Monitoring
- Live detection of sensor usage by apps
- Real-time status indicators for microphone, camera, location, and clipboard
- Background monitoring with minimal battery impact

### 📊 Analytics & Insights
- Visual charts showing sensor usage patterns
- Top apps by sensor access frequency
- Historical data analysis with customizable time ranges
- Usage statistics and trends

### 🔔 Smart Notifications
- Instant alerts when apps access sensitive sensors
- Daily privacy summary notifications
- Customizable notification preferences
- Privacy tips and recommendations

### 📝 Detailed Logging
- Comprehensive activity logs with timestamps
- Filter logs by app or sensor type
- Event details including duration and frequency
- Export capabilities for data analysis

### ⚙️ Permissions Management
- Overview of all app permissions
- Visual permission matrix
- Quick access to system permission settings
- Permission usage statistics

### 🔒 Privacy-First Design
- All data stored locally using SQLite/Hive
- No data sent to external servers
- User-controlled data retention policies
- Complete data deletion options

## Tech Stack 🛠️

| Component | Technology |
|-----------|------------|
| **Frontend** | Flutter (Dart) |
| **Native Android** | Kotlin |
| **Database** | Hive (Local Storage) |
| **Charts** | fl_chart |
| **Notifications** | flutter_local_notifications |
| **Permissions** | permission_handler |
| **State Management** | Provider |
| **Platform Channels** | MethodChannel & EventChannel |

## Architecture 🏗️

```
lib/
├── main.dart                    # App entry point
├── models/                      # Data models
│   ├── sensor_event.dart       # Sensor usage event model
│   └── app_permission.dart     # App permission model
├── services/                    # Business logic
│   ├── platform_channel_service.dart    # Native communication
│   ├── sensor_monitor_service.dart      # Main monitoring service
│   └── notification_service.dart        # Notification handling
├── data/                        # Data layer
│   └── database_helper.dart    # Local database operations
└── ui/                         # User interface
    ├── home_screen.dart        # Dashboard with live status
    ├── log_screen.dart         # Activity logs
    ├── permissions_screen.dart # App permissions overview
    ├── analytics_screen.dart   # Charts and statistics
    └── settings_screen.dart    # App settings
```

## Android Implementation 📱

The app uses advanced Android APIs to monitor sensor usage:

- **AppOpsManager**: Tracks app operations and sensor access
- **UsageStatsManager**: Monitors app usage patterns
- **Platform Channels**: Bridges Flutter and native Android code
- **Background Services**: Continuous monitoring with minimal impact

### Required Permissions

```xml
<uses-permission android:name="android.permission.PACKAGE_USAGE_STATS" />
<uses-permission android:name="android.permission.GET_TASKS" />
<uses-permission android:name="android.permission.QUERY_ALL_PACKAGES" />
<uses-permission android:name="android.permission.POST_NOTIFICATIONS" />
```

## Getting Started 🚀

### Prerequisites
- Flutter SDK (3.8.0+)
- Android Studio with Android SDK
- Android device/emulator (API 21+)

### Installation

1. **Clone the repository**
   ```bash
   git clone https://github.com/yourusername/privacy_analyzer.git
   cd privacy_analyzer
   ```

2. **Install dependencies**
   ```bash
   flutter pub get
   ```

3. **Generate Hive adapters**
   ```bash
   dart run build_runner build
   ```

4. **Run the app**
   ```bash
   flutter run
   ```

### First-Time Setup

1. **Grant Usage Access Permission**
   - Go to Settings > Apps > Special Access > Usage Access
   - Enable Privacy Analyzer

2. **Enable Notifications**
   - Allow notification permissions when prompted
   - Customize notification settings in the app

3. **Start Monitoring**
   - Tap "Start Monitoring" on the dashboard
   - The app will begin tracking sensor usage

## Usage Guide 📖

### Dashboard
- **Live Status**: Real-time sensor activity indicators
- **Quick Stats**: Recent activity summary
- **Start/Stop**: Control monitoring with one tap

### Activity Logs
- **Filter Options**: By app, sensor type, or time range
- **Detailed Events**: Timestamps, duration, and app details
- **Export Data**: Save logs for external analysis

### Analytics
- **Usage Charts**: Visual representation of sensor access patterns
- **Top Apps**: Most active apps by sensor usage
- **Trends**: Historical data analysis

### Permissions
- **App Overview**: All installed apps and their permissions
- **Permission Matrix**: Visual grid of app capabilities
- **Quick Actions**: Direct links to system settings

### Settings
- **Notifications**: Customize alert preferences
- **Data Retention**: Control how long logs are kept
- **Privacy**: Clear data and manage storage

## Privacy & Security 🔐

Privacy Analyzer is built with privacy as the core principle:

- **Local-Only Data**: All information stays on your device
- **No Tracking**: No analytics, telemetry, or user tracking
- **Open Source**: Transparent code for security review
- **User Control**: Complete control over data and settings
- **Minimal Permissions**: Only requests necessary permissions

## Contributing 🤝

We welcome contributions! Please see our [Contributing Guide](CONTRIBUTING.md) for details.

### Development Setup

1. Fork the repository
2. Create a feature branch
3. Make your changes
4. Add tests if applicable
5. Submit a pull request

## Known Limitations ⚠️

- **Android Only**: iOS has stricter privacy controls that prevent this type of monitoring
- **API Level Requirements**: Some features require Android 10+ (API 29+)
- **System Apps**: Cannot monitor system-level sensor access
- **Battery Optimization**: May be affected by aggressive battery optimization settings

## Roadmap 🗺️

- [ ] Enhanced analytics with ML insights
- [ ] Export data to CSV/JSON formats
- [ ] Custom notification rules and filters
- [ ] Widget support for quick status
- [ ] Dark mode theme improvements
- [ ] Accessibility enhancements

## License 📄

This project is licensed under the MIT License - see the [LICENSE](LICENSE) file for details.

## Support 💬

- **Issues**: Report bugs on [GitHub Issues](https://github.com/yourusername/privacy_analyzer/issues)
- **Discussions**: Join conversations in [GitHub Discussions](https://github.com/yourusername/privacy_analyzer/discussions)
- **Email**: Contact us at privacy-analyzer@example.com

## Acknowledgments 🙏

- Flutter team for the amazing framework
- Android team for the privacy-focused APIs
- Open source community for the excellent packages used

---

**Made with ❤️ for privacy-conscious users**
## 📱 Screenshots

### 📊 Analytics Overview
![Analytics](images/analytics.jpeg)

### 🏠 Dashboard
![Dashboard](images/dashboard.jpeg)

### 📋 Access Logs
![Logs](images/logs.jpeg)

### 🔐 Permissions Manager
![Permissions](images/permissions.jpeg)

### ⚙️ Settings - General
![Settings 1](images/settings_1.jpeg)

### ⚙️ Settings - Notifications
![Settings 2](images/settings_2.jpeg)

### ⚙️ Settings - Privacy
![Settings 3](images/settings_3.jpeg)