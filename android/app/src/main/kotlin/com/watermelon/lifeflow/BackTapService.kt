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
    private val detector = BackTapDetector(onCandidateAccepted = { vibrate(15L) })

    override fun onCreate() {
        super.onCreate()
        AppForegroundTracker.ensureRegistered(application)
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
        if (AppForegroundTracker.isAppInForeground) {
            // LifeFlow already has the user's attention (the main app or the
            // popup itself is on screen) — Android's background-activity-
            // launch restriction doesn't apply here, so we can open the
            // popup directly instead of routing through a notification tap.
            startActivity(buildLaunchIntent())
        } else {
            showTriggerNotification()
        }
    }

    private fun buildLaunchIntent(): Intent = Intent(this, QuickAddActivity::class.java).apply {
        flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP
    }

    private fun vibrate(durationMs: Long = 40L) {
        val effect = VibrationEffect.createOneShot(durationMs, VibrationEffect.DEFAULT_AMPLITUDE)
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

        val pendingIntent = PendingIntent.getActivity(
            this,
            1,
            buildLaunchIntent(),
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )

        val notification = NotificationCompat.Builder(this, TRIGGER_CHANNEL_ID)
            .setSmallIcon(R.drawable.ic_stat_quick_add)
            .setContentTitle("Quick Add")
            .setContentText("Double-tap detected — tap to add")
            .setSubText("LifeFlow Quick Add")
            .setPriority(NotificationCompat.PRIORITY_HIGH)
            .setCategory(NotificationCompat.CATEGORY_REMINDER)
            // Not sensitive — safe to show in full on the lock screen rather
            // than being redacted to "New notification" for users who have
            // "hide sensitive content" enabled system-wide.
            .setVisibility(NotificationCompat.VISIBILITY_PUBLIC)
            // We already trigger our own vibration pattern in code (a light
            // tick on candidate acceptance, a fuller buzz on confirmation) —
            // this avoids the channel's own default sound/vibration doubling
            // up on top of that. (No-op below API 31; the channel itself is
            // also configured with no sound/vibration in ensureTriggerChannel
            // for full coverage on older versions.)
            .setSilent(true)
            .setAutoCancel(true)
            .setTimeoutAfter(30000) // Auto-dismiss if left untapped, rather than sitting stale forever.
            .setContentIntent(pendingIntent)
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
            // We trigger our own vibration pattern in code instead — without
            // this, a fresh install of this channel would also buzz on its
            // own default pattern, doubling up on top of that.
            enableVibration(false)
            setSound(null, null)
        }
        manager.createNotificationChannel(channel)
    }
}
