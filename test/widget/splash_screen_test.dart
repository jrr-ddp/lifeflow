import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lifeflow/app/theme/lifeflow_theme.dart';
import 'package:lifeflow/app/theme/themed_splash_screen.dart';

import 'helpers/test_helpers.dart';

Widget _splash({
  Size size = const Size(411, 860),
  double textScale = 1,
  bool reduceMotion = false,
}) => ProviderScope(
  child: MaterialApp(
    theme: LifeFlowTheme.lightTheme,
    home: MediaQuery(
      data: MediaQueryData(
        size: size,
        textScaler: TextScaler.linear(textScale),
        disableAnimations: reduceMotion,
      ),
      child: const ThemedSplashScreen(),
    ),
  ),
);

Opacity _taglineOpacity(WidgetTester tester) => tester.widget<Opacity>(
  find
      .ancestor(
        of: find.text('One app for money, tasks & life'),
        matching: find.byType(Opacity),
      )
      .first,
);

void main() {
  setUpAll(loadRealisticFont);

  testWidgets('wording comes in after the logo, then stays', (tester) async {
    await tester.pumpWidget(_splash());
    await tester.pump(); // first frame of the intro
    expect(_taglineOpacity(tester).opacity, 0, reason: 'not yet');
    await tester.pump(const Duration(milliseconds: 1600));
    expect(_taglineOpacity(tester).opacity, 1);
    expect(find.text('L'), findsOneWidget, reason: 'name letter by letter');
    // Keeps looping (floating logo, dots) without errors.
    await tester.pump(const Duration(seconds: 3));
    expect(tester.takeException(), isNull);
  });

  testWidgets('with animations off everything shows at once', (tester) async {
    await tester.pumpWidget(_splash(reduceMotion: true));
    await tester.pump();
    expect(_taglineOpacity(tester).opacity, 1);
  });

  testWidgets('fits small phones with large text', (tester) async {
    for (final size in const [Size(320, 568), Size(360, 640)]) {
      for (final scale in [1.0, 1.3]) {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1;
        await tester.pumpWidget(_splash(size: size, textScale: scale));
        await tester.pump(const Duration(milliseconds: 1600));
        expect(tester.takeException(), isNull, reason: '$size @ $scale');
      }
    }
    addTearDown(tester.view.reset);
  });
}
