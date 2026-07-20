package com.watermelon.lifeflow

import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Context
import android.content.Intent
import android.hardware.Sensor
import android.hardware.SensorEvent
import android.hardware.SensorEventListener
import android.hardware.SensorManager
import android.os.Build
import android.os.IBinder
import android.os.SystemClock
import android.os.VibrationEffect
import android.os.Vibrator
import android.os.VibratorManager
import androidx.core.app.NotificationCompat
import androidx.core.app.NotificationManagerCompat

/**
 * Listens to the accelerometer while running as a foreground service and
 * fires the Quick Add popup on a double-tap on the back of the phone —
 * an Android equivalent of iOS's Back Tap accessibility gesture.
 *
 * The actual tap-detection heuristic lives in [BackTapDetector] (a plain
 * Kotlin class with no Android dependencies) so it can be unit-tested
 * directly — this class is just the Android plumbing around it.
 */
class BackTapService : Service(), SensorEventListener {

    companion object {
        private const val TRIGGER_CHANNEL_ID = "quick_add_backtap_trigger_channel"
        private const val TRIGGER_NOTIFICATION_ID = 90002

        fun start(context: Context) {
            val intent = Intent(context, BackTapService::class.java)
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                context.startForegroundService(intent)
            } else {
                context.startService(intent)
            }
        }

        fun stop(context: Context) {
            context.stopService(Intent(context, BackTapService::class.java))
        }
    }

    private var sensorManager: SensorManager? = null
    private val detector = BackTapDetector()

    override fun onCreate() {
        super.onCreate()
        sensorManager = getSystemService(Context.SENSOR_SERVICE) as? SensorManager
        val accelerometer = sensorManager?.getDefaultSensor(Sensor.TYPE_ACCELEROMETER)
        if (accelerometer != null) {
            sensorManager?.registerListener(this, accelerometer, SensorManager.SENSOR_DELAY_GAME)
        }
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        startForeground(
            QuickAddNotificationHelper.NOTIFICATION_ID,
            QuickAddNotificationHelper.buildNotification(this, backTapActive = true),
        )
        return START_STICKY
    }

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onDestroy() {
        sensorManager?.unregisterListener(this)
        super.onDestroy()
    }

    override fun onSensorChanged(event: SensorEvent) {
        val triggered = detector.onSample(
            event.values[0],
            event.values[1],
            event.values[2],
            SystemClock.elapsedRealtime(),
        )
        if (triggered) onDoubleTapDetected()
    }

    override fun onAccuracyChanged(sensor: Sensor?, accuracy: Int) {}

    private fun onDoubleTapDetected() {
        vibrate()
        showTriggerNotification()
    }

    private fun vibrate() {
        val effect = VibrationEffect.createOneShot(40, VibrationEffect.DEFAULT_AMPLITUDE)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            val manager = getSystemService(Context.VIBRATOR_MANAGER_SERVICE) as? VibratorManager
            manager?.defaultVibrator?.vibrate(effect)
        } else {
            @Suppress("DEPRECATION")
            val vibrator = getSystemService(Context.VIBRATOR_SERVICE) as? Vibrator
            vibrator?.vibrate(effect)
        }
    }

    private fun showTriggerNotification() {
        if (!QuickAddNotificationHelper.hasNotificationPermission(this)) return
        ensureTriggerChannel()

        val launchIntent = Intent(this, QuickAddActivity::class.java).apply {
            flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP
        }
        val pendingIntent = PendingIntent.getActivity(
            this,
            1,
            launchIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )

        // Full-screen intent is the OS-sanctioned way to launch an Activity from
        // a background service context (same mechanism alarm/call apps use).
        // It auto-launches when the screen is off/locked; while another app is
        // in the foreground it instead shows as a heads-up banner requiring a
        // tap — Android intentionally avoids hijacking the active screen.
        val notification = NotificationCompat.Builder(this, TRIGGER_CHANNEL_ID)
            .setSmallIcon(android.R.drawable.ic_input_add)
            .setContentTitle("Quick Add")
            .setContentText("Double-tap detected — tap to add")
            .setPriority(NotificationCompat.PRIORITY_HIGH)
            .setCategory(NotificationCompat.CATEGORY_REMINDER)
            .setAutoCancel(true)
            .setTimeoutAfter(6000)
            .setContentIntent(pendingIntent)
            .setFullScreenIntent(pendingIntent, true)
            .build()

        NotificationManagerCompat.from(this).notify(TRIGGER_NOTIFICATION_ID, notification)
    }

    private fun ensureTriggerChannel() {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return
        val manager = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        val channel = NotificationChannel(
            TRIGGER_CHANNEL_ID,
            "Back Tap Trigger",
            NotificationManager.IMPORTANCE_HIGH,
        ).apply {
            description = "Fires when a double back-tap gesture is detected"
        }
        manager.createNotificationChannel(channel)
    }
}
