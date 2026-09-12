import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

// Shared preferences key for the persisted theme mode — also read directly
// by quick_add_main.dart's standalone engine, which has no access to this
// provider's Riverpod state and needs to match the main app's theme, and by
// ExpenseWidgetProvider.kt so the home-screen Quick Add widget's card can
// follow the app's own theme toggle rather than just the phone's system
// dark mode.
const String themeModeStorageKey = 'theme_mode';

const _settingsChannel = MethodChannel('com.watermelon.lifeflow/settings');

// Theme mode state notifier
class ThemeNotifier extends StateNotifier<ThemeMode> {
  ThemeNotifier() : super(ThemeMode.system) {
    _loadTheme();
  }

  // Load saved theme
  Future<void> _loadTheme() async {
    final prefs = await SharedPreferences.getInstance();
    final themeString = prefs.getString(themeModeStorageKey);

    if (themeString != null) {
      state = ThemeMode.values.firstWhere(
        (e) => e.toString() == themeString,
        orElse: () => ThemeMode.system,
      );
    }
  }

  // Set theme and save preference
  Future<void> setTheme(ThemeMode mode) async {
    state = mode;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(themeModeStorageKey, mode.toString());

    // The Quick Add home-screen widget reads this same preference to match
    // its card to the app's theme, but its Android provider only redraws on
    // its own schedule (placement, resize, reboot) — nudge it now so the
    // change is visible immediately instead of on the next unrelated redraw.
    try {
      await _settingsChannel.invokeMethod('refreshQuickAddWidget');
    } catch (e) {
      debugPrint('⚠️ Failed to refresh Quick Add widget theme: $e');
    }
  }

  // Toggle between light and dark
  Future<void> toggleTheme() async {
    if (state == ThemeMode.light) {
      await setTheme(ThemeMode.dark);
    } else {
      await setTheme(ThemeMode.light);
    }
  }
}

// Provider
final themeProvider = StateNotifierProvider<ThemeNotifier, ThemeMode>(
  (ref) => ThemeNotifier(),
);
