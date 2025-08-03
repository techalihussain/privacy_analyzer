package com.techalihussain.privacy_analyzer

import android.app.AppOpsManager
import android.app.usage.UsageStatsManager
import android.content.Context
import android.content.Intent
import android.content.pm.ApplicationInfo
import android.content.pm.PackageManager
import android.os.Build
import android.provider.Settings
import androidx.annotation.NonNull
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel
import kotlinx.coroutines.*
import java.util.*
import kotlin.collections.HashMap

class MainActivity : FlutterActivity() {
    private val CHANNEL = "privacy_analyzer/sensor_monitor"
    private val EVENT_CHANNEL = "privacy_analyzer/sensor_events"
    
    private var methodChannel: MethodChannel? = null
    private var eventChannel: EventChannel? = null
    private var eventSink: EventChannel.EventSink? = null
    
    private var monitoringJob: Job? = null
    private var isMonitoring = false
    
    private val sensorMonitor = SensorMonitor()

    override fun configureFlutterEngine(@NonNull flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        
        methodChannel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL)
        methodChannel?.setMethodCallHandler { call, result ->
            when (call.method) {
                "initializeMonitoring" -> {
                    result.success(initializeMonitoring())
                }
                "startMonitoring" -> {
                    result.success(startMonitoring())
                }
                "stopMonitoring" -> {
                    result.success(stopMonitoring())
                }
                "getCurrentSensorStatus" -> {
                    result.success(getCurrentSensorStatus())
                }
                "getAppsWithPermissions" -> {
                    result.success(getAppsWithPermissions())
                }
                "hasUsageAccessPermission" -> {
                    result.success(hasUsageAccessPermission())
                }
                "requestUsageAccessPermission" -> {
                    requestUsageAccessPermission()
                    result.success(null)
                }
                else -> {
                    result.notImplemented()
                }
            }
        }
        
        eventChannel = EventChannel(flutterEngine.dartExecutor.binaryMessenger, EVENT_CHANNEL)
        eventChannel?.setStreamHandler(object : EventChannel.StreamHandler {
            override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
                eventSink = events
            }
            
            override fun onCancel(arguments: Any?) {
                eventSink = null
            }
        })
    }

    private fun initializeMonitoring(): Boolean {
        return try {
            sensorMonitor.initialize(this)
            true
        } catch (e: Exception) {
            false
        }
    }

    private fun startMonitoring(): Boolean {
        if (isMonitoring) return true
        
        if (!hasUsageAccessPermission()) {
            return false
        }
        
        isMonitoring = true
        monitoringJob = CoroutineScope(Dispatchers.IO).launch {
            while (isMonitoring) {
                try {
                    val events = sensorMonitor.checkSensorUsage()
                    events.forEach { event ->
                        withContext(Dispatchers.Main) {
                            eventSink?.success(event)
                        }
                    }
                    delay(2000) // Check every 2 seconds
                } catch (e: Exception) {
                    // Handle error
                }
            }
        }
        
        return true
    }

    private fun stopMonitoring(): Boolean {
        isMonitoring = false
        monitoringJob?.cancel()
        monitoringJob = null
        return true
    }

    private fun getCurrentSensorStatus(): Map<String, Boolean> {
        return sensorMonitor.getCurrentSensorStatus()
    }

    private fun getAppsWithPermissions(): List<Map<String, Any>> {
        val packageManager = packageManager
        val apps = mutableListOf<Map<String, Any>>()
        
        try {
            val installedApps = packageManager.getInstalledApplications(PackageManager.GET_META_DATA)
            
            for (appInfo in installedApps) {
                if (appInfo.flags and ApplicationInfo.FLAG_SYSTEM == 0) { // Only user apps
                    val appName = packageManager.getApplicationLabel(appInfo).toString()
                    val packageName = appInfo.packageName
                    
                    val permissions = HashMap<String, Boolean>()
                    permissions["hasMicPermission"] = hasPermission(packageName, android.Manifest.permission.RECORD_AUDIO)
                    permissions["hasCameraPermission"] = hasPermission(packageName, android.Manifest.permission.CAMERA)
                    permissions["hasLocationPermission"] = hasPermission(packageName, android.Manifest.permission.ACCESS_FINE_LOCATION) ||
                            hasPermission(packageName, android.Manifest.permission.ACCESS_COARSE_LOCATION)
                    permissions["hasClipboardPermission"] = true // Clipboard access is generally available
                    
                    val appData = HashMap<String, Any>()
                    appData["appName"] = appName
                    appData["packageName"] = packageName
                    appData.putAll(permissions)
                    
                    apps.add(appData)
                }
            }
        } catch (e: Exception) {
            // Handle error
        }
        
        return apps
    }

    private fun hasPermission(packageName: String, permission: String): Boolean {
        return try {
            packageManager.checkPermission(permission, packageName) == PackageManager.PERMISSION_GRANTED
        } catch (e: Exception) {
            false
        }
    }

    private fun hasUsageAccessPermission(): Boolean {
        val appOpsManager = getSystemService(Context.APP_OPS_SERVICE) as AppOpsManager
        val mode = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            appOpsManager.unsafeCheckOpNoThrow(
                AppOpsManager.OPSTR_GET_USAGE_STATS,
                android.os.Process.myUid(),
                packageName
            )
        } else {
            appOpsManager.checkOpNoThrow(
                AppOpsManager.OPSTR_GET_USAGE_STATS,
                android.os.Process.myUid(),
                packageName
            )
        }
        return mode == AppOpsManager.MODE_ALLOWED
    }

    private fun requestUsageAccessPermission() {
        val intent = Intent(Settings.ACTION_USAGE_ACCESS_SETTINGS)
        startActivity(intent)
    }
}

class SensorMonitor {
    private lateinit var context: Context
    private lateinit var appOpsManager: AppOpsManager
    private lateinit var usageStatsManager: UsageStatsManager
    private val lastEventTimes = mutableMapOf<String, Long>()

    fun initialize(context: Context) {
        this.context = context
        this.appOpsManager = context.getSystemService(Context.APP_OPS_SERVICE) as AppOpsManager
        this.usageStatsManager = context.getSystemService(Context.USAGE_STATS_SERVICE) as UsageStatsManager
    }

    fun checkSensorUsage(): List<Map<String, Any>> {
        val events = mutableListOf<Map<String, Any>>()
        
        try {
            // Check microphone usage
            events.addAll(checkMicrophoneUsage())
            
            // Check camera usage
            events.addAll(checkCameraUsage())
            
            // Check location usage
            events.addAll(checkLocationUsage())
            
        } catch (e: Exception) {
            // Handle error
        }
        
        return events
    }

    private fun checkMicrophoneUsage(): List<Map<String, Any>> {
        val events = mutableListOf<Map<String, Any>>()
        
        try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                val packageManager = context.packageManager
                val installedApps = packageManager.getInstalledApplications(PackageManager.GET_META_DATA)
                
                for (appInfo in installedApps) {
                    if (appInfo.flags and ApplicationInfo.FLAG_SYSTEM == 0) {
                        val packageName = appInfo.packageName
                        val appName = packageManager.getApplicationLabel(appInfo).toString()
                        
                        // Check if app is currently using microphone
                        val isUsingMic = isAppUsingSensor(packageName, AppOpsManager.OPSTR_RECORD_AUDIO)
                        val eventKey = "${packageName}_mic"
                        val currentTime = System.currentTimeMillis()
                        val lastTime = lastEventTimes[eventKey] ?: 0
                        
                        // Only create event if status changed or it's been more than 2 minutes
                        if (isUsingMic && (currentTime - lastTime > 120000)) {
                            val event = createSensorEvent(appName, packageName, "microphone", isUsingMic, currentTime)
                            events.add(event)
                            lastEventTimes[eventKey] = currentTime
                        }
                    }
                }
            }
        } catch (e: Exception) {
            // Handle error
        }
        
        return events
    }

    private fun checkCameraUsage(): List<Map<String, Any>> {
        val events = mutableListOf<Map<String, Any>>()
        
        try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                val packageManager = context.packageManager
                val installedApps = packageManager.getInstalledApplications(PackageManager.GET_META_DATA)
                
                for (appInfo in installedApps) {
                    if (appInfo.flags and ApplicationInfo.FLAG_SYSTEM == 0) {
                        val packageName = appInfo.packageName
                        val appName = packageManager.getApplicationLabel(appInfo).toString()
                        
                        val isUsingCamera = isAppUsingSensor(packageName, AppOpsManager.OPSTR_CAMERA)
                        val eventKey = "${packageName}_camera"
                        val currentTime = System.currentTimeMillis()
                        val lastTime = lastEventTimes[eventKey] ?: 0
                        
                        if (isUsingCamera && (currentTime - lastTime > 120000)) {
                            val event = createSensorEvent(appName, packageName, "camera", isUsingCamera, currentTime)
                            events.add(event)
                            lastEventTimes[eventKey] = currentTime
                        }
                    }
                }
            }
        } catch (e: Exception) {
            // Handle error
        }
        
        return events
    }

    private fun checkLocationUsage(): List<Map<String, Any>> {
        val events = mutableListOf<Map<String, Any>>()
        
        try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                val packageManager = context.packageManager
                val installedApps = packageManager.getInstalledApplications(PackageManager.GET_META_DATA)
                
                for (appInfo in installedApps) {
                    if (appInfo.flags and ApplicationInfo.FLAG_SYSTEM == 0) {
                        val packageName = appInfo.packageName
                        val appName = packageManager.getApplicationLabel(appInfo).toString()
                        
                        val isUsingLocation = isAppUsingSensor(packageName, AppOpsManager.OPSTR_FINE_LOCATION) ||
                                isAppUsingSensor(packageName, AppOpsManager.OPSTR_COARSE_LOCATION)
                        val eventKey = "${packageName}_location"
                        val currentTime = System.currentTimeMillis()
                        val lastTime = lastEventTimes[eventKey] ?: 0
                        
                        if (isUsingLocation && (currentTime - lastTime > 120000)) {
                            val event = createSensorEvent(appName, packageName, "location", isUsingLocation, currentTime)
                            events.add(event)
                            lastEventTimes[eventKey] = currentTime
                        }
                    }
                }
            }
        } catch (e: Exception) {
            // Handle error
        }
        
        return events
    }

    private fun isAppUsingSensor(packageName: String, opString: String): Boolean {
        return try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                val uid = context.packageManager.getApplicationInfo(packageName, 0).uid
                val mode = appOpsManager.unsafeCheckOpNoThrow(opString, uid, packageName)
                mode == AppOpsManager.MODE_ALLOWED
            } else {
                false
            }
        } catch (e: Exception) {
            false
        }
    }

    private fun createSensorEvent(
        appName: String,
        packageName: String,
        sensorType: String,
        isActive: Boolean,
        timestamp: Long
    ): Map<String, Any> {
        return mapOf(
            "appName" to appName,
            "packageName" to packageName,
            "sensorType" to sensorType,
            "isActive" to isActive,
            "timestamp" to timestamp,
            "duration" to 0
        )
    }

    fun getCurrentSensorStatus(): Map<String, Boolean> {
        return mapOf(
            "microphone" to false, // Would need more complex implementation
            "camera" to false,
            "location" to false,
            "clipboard" to false
        )
    }
}