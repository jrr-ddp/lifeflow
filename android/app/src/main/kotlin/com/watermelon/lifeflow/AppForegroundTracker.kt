package com.watermelon.lifeflow

import android.app.Activity
import android.app.Application
import android.os.Bundle

/**
 * Tracks whether any of this app's own Activities is currently resumed, so
 * BackTapService can decide whether it's safe to open QuickAddActivity
 * directly instead of going through a tap-to-open notification.
 *
 * Android's background-activity-launch restrictions (and the Play Store
 * policy restricting USE_FULL_SCREEN_INTENT to alarm/call apps) only block
 * a Service from starting an Activity when the app has no visible UI of its
 * own. When our own app already has the user's attention — LifeFlow or the
 * Quick Add popup is already on screen — that exemption applies and a
 * direct startActivity() from the Service works with no special permission.
 */
object AppForegroundTracker : Application.ActivityLifecycleCallbacks {
    private var resumedCount = 0
    private var registered = false

    val isAppInForeground: Boolean
        get() = resumedCount > 0

    fun ensureRegistered(application: Application) {
        if (registered) return
        registered = true
        application.registerActivityLifecycleCallbacks(this)
    }

    override fun onActivityResumed(activity: Activity) {
        resumedCount++
    }

    override fun onActivityPaused(activity: Activity) {
        resumedCount = (resumedCount - 1).coerceAtLeast(0)
    }

    override fun onActivityCreated(activity: Activity, savedInstanceState: Bundle?) {}
    override fun onActivityStarted(activity: Activity) {}
    override fun onActivityStopped(activity: Activity) {}
    override fun onActivitySaveInstanceState(activity: Activity, outState: Bundle) {}
    override fun onActivityDestroyed(activity: Activity) {}
}
