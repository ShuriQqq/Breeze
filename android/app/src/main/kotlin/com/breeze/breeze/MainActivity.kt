package com.breeze.breeze

import android.Manifest
import android.content.Intent
import android.content.pm.PackageManager
import android.os.Build
import android.os.Bundle
import androidx.core.app.ActivityCompat
import androidx.core.content.ContextCompat
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private val systemChannelName = "com.breeze.breeze/system"
    private val reminderChannelName = "com.breeze.breeze/reminder"
    private val notifPermissionRequestCode = 9301

    private var systemChannel: MethodChannel? = null
    private var pendingOpenToday = false
    private var pendingPermissionResult: MethodChannel.Result? = null

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        if (isOpenTodayIntent(intent)) {
            pendingOpenToday = true
        }
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        if (isOpenTodayIntent(intent)) {
            pendingOpenToday = false
            systemChannel?.invokeMethod("openToday", null)
        }
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        systemChannel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, systemChannelName).apply {
            setMethodCallHandler { call, result ->
                when (call.method) {
                    "consumeInitialOpenToday" -> {
                        val value = pendingOpenToday
                        pendingOpenToday = false
                        result.success(value)
                    }
                    else -> result.notImplemented()
                }
            }
        }

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, reminderChannelName).apply {
            setMethodCallHandler { call, result ->
                when (call.method) {
                    "scheduleDailyReminder" -> {
                        val hour = call.argument<Int>("hour") ?: 20
                        val minute = call.argument<Int>("minute") ?: 0
                        BreezeReminderScheduler.scheduleDaily(this@MainActivity, hour, minute)
                        result.success(true)
                    }
                    "cancelDailyReminder" -> {
                        BreezeReminderScheduler.cancelDaily(this@MainActivity)
                        result.success(true)
                    }
                    "requestNotificationPermission" -> {
                        requestPostNotifications(result)
                    }
                    else -> result.notImplemented()
                }
            }
        }
    }

    private fun isOpenTodayIntent(intent: Intent?): Boolean {
        val data = intent?.data ?: return false
        return data.scheme == "breeze" && data.host == "today"
    }

    private fun requestPostNotifications(result: MethodChannel.Result) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.TIRAMISU) {
            result.success(true)
            return
        }
        val granted = ContextCompat.checkSelfPermission(
            this,
            Manifest.permission.POST_NOTIFICATIONS,
        ) == PackageManager.PERMISSION_GRANTED
        if (granted) {
            result.success(true)
            return
        }
        pendingPermissionResult?.success(false)
        pendingPermissionResult = result
        ActivityCompat.requestPermissions(
            this,
            arrayOf(Manifest.permission.POST_NOTIFICATIONS),
            notifPermissionRequestCode,
        )
    }

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray,
    ) {
        if (requestCode == notifPermissionRequestCode) {
            val granted = grantResults.isNotEmpty() &&
                grantResults[0] == PackageManager.PERMISSION_GRANTED
            pendingPermissionResult?.success(granted)
            pendingPermissionResult = null
            return
        }
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
    }
}
