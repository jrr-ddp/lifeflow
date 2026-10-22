package com.watermelon.lifeflow

import android.content.Intent
import android.media.RingtoneManager
import android.net.Uri
import android.os.Build
import android.provider.Settings
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterFragmentActivity() {

    private val SETTINGS_CHANNEL = "com.watermelon.lifeflow/settings"

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, SETTINGS_CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "openNotificationSettings" -> {
                        openNotificationSettings()
                        result.success(null)
                    }
                    "getAlarmSoundUri" -> {
                        // Returns the device's default alarm ringtone URI string.
                        // flutter_local_notifications accepts this as a UriAndroidNotificationSound.
                        val uri = RingtoneManager.getDefaultUri(RingtoneManager.TYPE_ALARM)
                            ?: RingtoneManager.getDefaultUri(RingtoneManager.TYPE_RINGTONE)
                        result.success(uri?.toString())
                    }
                    "showQuickAddNotification" -> {
                        QuickAddNotificationHelper.show(this)
                        result.success(null)
                    }
                    "hideQuickAddNotification" -> {
                        QuickAddNotificationHelper.hide(this)
                        result.success(null)
                    }
                    "startBackTapService" -> {
                        BackTapService.start(this)
                        result.success(null)
                    }
                    "stopBackTapService" -> {
                        BackTapService.stop(this)
                        result.success(null)
                    }
                    "refreshQuickAddWidget" -> {
                        ExpenseWidgetProvider.refreshAll(this)
                        result.success(null)
                    }
                    else -> result.notImplemented()
                }
            }
    }

    private fun openNotificationSettings() {
        val intent = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            // Android 8+ — shows all notification channels with sound picker per channel
            Intent(Settings.ACTION_APP_NOTIFICATION_SETTINGS).apply {
                putExtra(Settings.EXTRA_APP_PACKAGE, packageName)
            }
        } else {
            // Android < 8 — fall back to app details
            Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS).apply {
                data = Uri.fromParts("package", packageName, null)
            }
        }
        intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        startActivity(intent)
    }
}
