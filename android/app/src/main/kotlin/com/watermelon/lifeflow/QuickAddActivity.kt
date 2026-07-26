package com.watermelon.lifeflow

import android.os.Build
import android.os.Bundle
import android.view.WindowManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.android.FlutterActivityLaunchConfigs
import io.flutter.embedding.android.RenderMode

/**
 * Launched from the home-screen "Add Expense" widget. Runs a separate,
 * minimal Flutter engine (Dart entry point `quickAddMain`) instead of the
 * app's normal `main`, so it skips the splash screen, auth gate, Firebase
 * and RevenueCat init that the full app pays for on every cold start.
 */
class QuickAddActivity : FlutterActivity() {
    override fun getDartEntrypointFunctionName(): String = "quickAddMain"

    // A transparent background only works with TextureView — the default
    // SurfaceView render mode cannot render transparently and Flutter throws
    // at launch if the two are combined.
    override fun getRenderMode(): RenderMode = RenderMode.texture

    override fun getBackgroundMode(): FlutterActivityLaunchConfigs.BackgroundMode {
        return FlutterActivityLaunchConfigs.BackgroundMode.transparent
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        // Show directly over the lock screen and wake the display — without
        // this, tapping the Back Tap trigger notification while the phone is
        // locked just sits behind the keyguard and the user has to swipe/PIN
        // through it before Quick Add ever appears. LifeFlow's own PIN/
        // biometric gate inside QuickAddScreen still applies afterwards if
        // App Lock is enabled, so this doesn't weaken that protection.
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O_MR1) {
            setShowWhenLocked(true)
            setTurnScreenOn(true)
        } else {
            @Suppress("DEPRECATION")
            window.addFlags(
                WindowManager.LayoutParams.FLAG_SHOW_WHEN_LOCKED or
                    WindowManager.LayoutParams.FLAG_TURN_SCREEN_ON or
                    WindowManager.LayoutParams.FLAG_DISMISS_KEYGUARD,
            )
        }
    }
}
