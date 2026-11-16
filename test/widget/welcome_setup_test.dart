import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lifeflow/features/onboarding/welcome_setup_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'helpers/test_helpers.dart';

Widget _app({
  bool dark = false,
  Size size = const Size(411, 860),
  double scale = 1,
}) => ProviderScope(
  child: MaterialApp(
    theme: ThemeData(brightness: dark ? Brightness.dark : Brightness.light),
    home: MediaQuery(
      data: MediaQueryData(size: size, textScaler: TextScaler.linear(scale)),
      child: const WelcomeSetupScreen(),
    ),
  ),
);

Future<void> _settle(WidgetTester tester) async {
  await tester.pump(const Duration(milliseconds: 100));
  await tester.pump(const Duration(milliseconds: 600));
}

void main() {
  setUpAll(loadRealisticFont);
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('walks currency → account → reminders → done and finishes', (
    tester,
  ) async {
    await tester.pumpWidget(_app());
    await _settle(tester);
    expect(find.text('Welcome to LifeFlow'), findsOneWidget);

    await tester.tap(find.textContaining('Continue with'));
    await _settle(tester);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getBool(WelcomeSetupScreen.currencyKey), isTrue);
    expect(find.text('Add your first account'), findsOneWidget);

    await tester.tap(find.text('Skip for now'));
    await _settle(tester);
    expect(find.text('Never miss a due date'), findsOneWidget);

    await tester.tap(find.text('Not now'));
    await _settle(tester);
    expect(find.text("You're all set"), findsOneWidget);

    // Back arrow returns one step.
    await tester.tap(find.byTooltip('Back'));
    await _settle(tester);
    expect(find.text('Never miss a due date'), findsOneWidget);
    await tester.tap(find.text('Not now'));
    await _settle(tester);

    await tester.tap(find.text('Start using LifeFlow'));
    await _settle(tester);
    expect(prefs.getBool(WelcomeSetupScreen.firstLaunchKey), isFalse);
  });

  for (final dark in [false, true]) {
    testWidgets('every step fits small phones with large text '
        '(${dark ? 'dark' : 'light'})', (tester) async {
      for (final size in const [Size(320, 568), Size(360, 640)]) {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1;
        await tester.pumpWidget(_app(dark: dark, size: size, scale: 1.3));
        await _settle(tester);
        expect(tester.takeException(), isNull, reason: 'currency $size');
        await tester.tap(find.textContaining('Continue with'));
        await _settle(tester);
        expect(tester.takeException(), isNull, reason: 'account $size');
        await tester.tap(find.text('Skip for now'));
        await _settle(tester);
        expect(tester.takeException(), isNull, reason: 'reminders $size');
        await tester.tap(find.text('Not now'));
        await _settle(tester);
        expect(tester.takeException(), isNull, reason: 'done $size');
        expect(find.text("You're all set"), findsOneWidget);
        // Fresh start for the next size.
        await tester.pumpWidget(const SizedBox());
        SharedPreferences.setMockInitialValues({});
      }
      addTearDown(tester.view.reset);
    });
  }
}
