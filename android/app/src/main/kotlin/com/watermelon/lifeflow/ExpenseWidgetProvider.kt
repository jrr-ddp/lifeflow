package com.watermelon.lifeflow

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.content.res.Configuration
import android.os.Bundle
import android.widget.RemoteViews
import androidx.core.content.ContextCompat

/** Home-screen widget with a single "+ Add Expense" tap target. */
class ExpenseWidgetProvider : AppWidgetProvider() {
    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
    ) {
        for (appWidgetId in appWidgetIds) {
            pushWidget(context, appWidgetManager, appWidgetId)
        }
    }

    // Fires whenever the user resizes the widget (and once right after it's
    // placed, with its actual initial size) — used to swap in a layout whose
    // mark/badge/text sizing matches the new tile size, instead of a single
    // fixed size floating small in a large card or clipping in a small one.
    override fun onAppWidgetOptionsChanged(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetId: Int,
        newOptions: Bundle,
    ) {
        pushWidget(context, appWidgetManager, appWidgetId, newOptions)
    }

    private fun pushWidget(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetId: Int,
        options: Bundle = appWidgetManager.getAppWidgetOptions(appWidgetId),
    ) {
        val layout = pickLayout(options)
        val views = RemoteViews(context.packageName, layout)
        // The compact tier has no subtitle — setting a colour on a view the
        // layout doesn't contain makes the launcher show "Problem loading
        // widget", so only touch it where it exists.
        applyTheme(context, views, hasSubtitle = layout != R.layout.widget_add_expense_compact)

        val launchIntent = Intent(context, QuickAddActivity::class.java).apply {
            flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP
        }
        val pendingIntent = PendingIntent.getActivity(
            context,
            appWidgetId,
            launchIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
        views.setOnClickPendingIntent(R.id.widget_add_expense_root, pendingIntent)

        appWidgetManager.updateAppWidget(appWidgetId, views)
    }

    /** Picks a layout tier from the widget's current placed width in dp. */
    private fun pickLayout(options: Bundle): Int {
        val widthDp = options.getInt(AppWidgetManager.OPTION_APPWIDGET_MIN_WIDTH, 0)
        return when {
            widthDp <= 0 -> R.layout.widget_add_expense // size not reported yet
            // Breakpoints leave room for "Quick Add" next to the logo tile
            // and the "+" button without the label being cut off.
            widthDp >= 300 -> R.layout.widget_add_expense_large
            widthDp >= 200 -> R.layout.widget_add_expense
            else -> R.layout.widget_add_expense_compact
        }
    }

    /**
     * Picks the widget's card + text color to match the app's own in-app
     * theme toggle (Settings/dashboard moon icon) — not just the phone's
     * system dark mode. The two can disagree (e.g. app forced to Dark while
     * the phone itself is in Light mode); the widget is drawn by the
     * launcher process via plain resource-qualifier resolution, which can
     * only ever see the *system* setting, so this reads the same
     * SharedPreferences file the Flutter `shared_preferences` plugin writes
     * to and picks explicitly-named (non-qualified) drawables/colors instead.
     */
    private fun applyTheme(context: Context, views: RemoteViews, hasSubtitle: Boolean) {
        val flutterPrefs = context.getSharedPreferences("FlutterSharedPreferences", Context.MODE_PRIVATE)
        val themeModePref = flutterPrefs.getString("flutter.theme_mode", null)

        val isDark = when (themeModePref) {
            "ThemeMode.dark" -> true
            "ThemeMode.light" -> false
            else -> {
                val uiMode = context.resources.configuration.uiMode and Configuration.UI_MODE_NIGHT_MASK
                uiMode == Configuration.UI_MODE_NIGHT_YES
            }
        }

        views.setInt(
            R.id.widget_add_expense_root,
            "setBackgroundResource",
            if (isDark) R.drawable.widget_card_dark else R.drawable.widget_card_light,
        )
        views.setTextColor(
            R.id.widget_quick_add_label,
            ContextCompat.getColor(
                context,
                if (isDark) R.color.widget_quick_add_text_dark else R.color.widget_quick_add_text,
            ),
        )
        if (hasSubtitle) {
            views.setTextColor(
                R.id.widget_quick_add_sub,
                ContextCompat.getColor(
                    context,
                    if (isDark) R.color.widget_quick_add_sub_dark else R.color.widget_quick_add_sub,
                ),
            )
        }
    }

    companion object {
        /** Forces every placed instance of this widget to redraw immediately —
         * called from Dart right after the user flips the in-app theme toggle,
         * since onUpdate otherwise only fires on its own schedule (widget
         * placement, resize, reboot), not on a Flutter-side preference change. */
        fun refreshAll(context: Context) {
            val manager = AppWidgetManager.getInstance(context)
            val component = ComponentName(context, ExpenseWidgetProvider::class.java)
            val ids = manager.getAppWidgetIds(component)
            if (ids.isEmpty()) return

            val intent = Intent(context, ExpenseWidgetProvider::class.java).apply {
                action = AppWidgetManager.ACTION_APPWIDGET_UPDATE
                putExtra(AppWidgetManager.EXTRA_APPWIDGET_IDS, ids)
            }
            context.sendBroadcast(intent)
        }
    }
}
