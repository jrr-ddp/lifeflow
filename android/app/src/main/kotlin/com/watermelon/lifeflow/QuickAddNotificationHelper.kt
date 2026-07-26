package com.watermelon.lifeflow

import android.Manifest
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.os.Build
import androidx.core.app.ActivityCompat
import androidx.core.app.NotificationCompat
import androidx.core.app.NotificationManagerCompat

object QuickAddNotificationHelper {
    const val CHANNEL_ID = "quick_add_persistent_channel"
    const val NOTIFICATION_ID = 90001

    /// Shows the plain, standalone persistent shortcut (Back Tap not active).
    fun show(context: Context) {
        if (!hasNotificationPermission(context)) return
        ensureChannel(context)
        NotificationManagerCompat.from(context).notify(
            NOTIFICATION_ID,
            buildNotification(context, backTapActive = false),
        )
    }

    fun hide(context: Context) {
        NotificationManagerCompat.from(context).cancel(NOTIFICATION_ID)
    }

    fun hasNotificationPermission(context: Context): Boolean {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.TIRAMISU) return true
        return ActivityCompat.checkSelfPermission(context, Manifest.permission.POST_NOTIFICATIONS) ==
            PackageManager.PERMISSION_GRANTED
    }

    /// Shared by the plain toggle and BackTapService's startForeground() call so
    /// enabling both features only ever shows one notification, not two.
    fun buildNotification(context: Context, backTapActive: Boolean): Notification {
        ensureChannel(context)

        val launchIntent = Intent(context, QuickAddActivity::class.java).apply {
            flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP
        }
        val pendingIntent = PendingIntent.getActivity(
            context,
            0,
            launchIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )

        val text = if (backTapActive) {
            "Tap to add, or double-tap the back of your phone — anywhere"
        } else {
            "Tap to add an expense, income, or task"
        }

        return NotificationCompat.Builder(context, CHANNEL_ID)
            .setSmallIcon(R.drawable.ic_stat_quick_add)
            .setContentTitle("Quick Add")
            .setContentText(text)
            .setOngoing(true)
            .setAutoCancel(false)
            .setOnlyAlertOnce(true)
            .setPriority(NotificationCompat.PRIORITY_LOW)
            .setCategory(NotificationCompat.CATEGORY_REMINDER)
            // Not sensitive — safe to show in full on the lock screen.
            .setVisibility(NotificationCompat.VISIBILITY_PUBLIC)
            .setContentIntent(pendingIntent)
            .build()
    }

    private fun ensureChannel(context: Context) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return
        val manager = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        val channel = NotificationChannel(
            CHANNEL_ID,
            "Quick Add Shortcut",
            NotificationManager.IMPORTANCE_LOW,
        ).apply {
            description = "Persistent shortcut to quickly add an expense, income, or task"
            setShowBadge(false)
        }
        manager.createNotificationChannel(channel)
    }
}
