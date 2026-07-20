import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app/theme/lifeflow_theme.dart';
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

  runApp(
    ProviderScope(
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: LifeFlowTheme.lightTheme,
        darkTheme: LifeFlowTheme.darkTheme,
        home: const QuickAddScreen(),
      ),
    ),
  );
}
