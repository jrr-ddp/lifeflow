import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lifeflow/app/theme/lifeflow_theme.dart';
import 'package:lifeflow/core/widgets/module_header.dart';

void main() {
  test('greeting follows the time of day', () {
    expect(greetingFor(DateTime(2026, 11, 14, 8)), 'Good morning');
    expect(greetingFor(DateTime(2026, 11, 14, 13)), 'Good afternoon');
    expect(greetingFor(DateTime(2026, 11, 14, 20)), 'Good evening');
  });

  testWidgets('module bar shows title, subtitle and working actions', (
    tester,
  ) async {
    var taps = 0;
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          theme: LifeFlowTheme.lightTheme,
          home: Scaffold(
            appBar: AppBar(
              toolbarHeight: kModuleToolbarHeight,
              title: const ModuleTitle(
                icon: Icons.task_alt_rounded,
                color: Colors.blue,
                title: 'Tasks',
                subtitle: 'Plan your day',
              ),
              actions: [
                HeaderAction(
                  icon: Icons.tune_rounded,
                  tooltip: 'Filter tasks',
                  showDot: true,
                  onPressed: () => taps++,
                ),
                SettingsAction(onPressed: () => taps++),
                const ThemeToggleAction(),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Tasks'), findsOneWidget);
    expect(find.text('Plan your day'), findsOneWidget);

    await tester.tap(find.byTooltip('Filter tasks'));
    await tester.tap(find.byTooltip('Settings'));
    await tester.pumpAndSettle();
    expect(taps, 2);
    expect(find.byTooltip('Dark theme'), findsOneWidget);
  });
}
