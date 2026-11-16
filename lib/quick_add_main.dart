import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app/theme/lifeflow_theme.dart';
import 'app/theme/theme_provider.dart';
import 'core/widgets/keyboard_dismiss.dart';
import 'data/local/isar_service.dart';
import 'features/money/quick_add_screen.dart';

/// Dart entry point for the "Add Expense" home-screen widget.
///
/// Launched by `QuickAddActivity` (Android) as a separate Flutter engine so
/// it can skip the main app's splash screen, auth gate, Firebase and
/// RevenueCat init — see the "Quick-Add Expense Widget" plan for why that
/// matters (splash alone would add 2+ seconds before the user can type).
@pragma('vm:entry-point')
void quickAddMain() {
  WidgetsFlutterBinding.ensureInitialized();
  // Kick off the Isar attach immediately; QuickAddScreen awaits it too, so
  // this just lets the IO start before the first frame instead of after.
  IsarService.open();
  _bootstrap();
}

Future<void> _bootstrap() async {
  // This engine has no access to the main app's themeProvider state, so it
  // reads the same persisted preference directly — otherwise it always
  // falls back to following the OS theme, which can disagree with a theme
  // the user explicitly picked in-app (e.g. Light while the OS is in Dark).
  final themeMode = await _loadThemeMode();

  runApp(
    ProviderScope(
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: LifeFlowTheme.lightTheme,
        darkTheme: LifeFlowTheme.darkTheme,
        themeMode: themeMode,
        builder: (context, child) =>
            KeyboardDismiss(child: child ?? const SizedBox.shrink()),
        home: const QuickAddScreen(),
      ),
    ),
  );
}

Future<ThemeMode> _loadThemeMode() async {
  final prefs = await SharedPreferences.getInstance();
  final themeString = prefs.getString(themeModeStorageKey);
  if (themeString == null) return ThemeMode.system;
  return ThemeMode.values.firstWhere(
    (e) => e.toString() == themeString,
    orElse: () => ThemeMode.system,
  );
}
