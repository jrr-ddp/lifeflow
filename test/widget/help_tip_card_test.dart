import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lifeflow/app/theme/lifeflow_theme.dart';
import 'package:lifeflow/features/dashboard/widgets/help_tip_card.dart';

import 'helpers/test_helpers.dart';

Widget _host(Widget child, {double width = 411, double textScale = 1}) =>
    MaterialApp(
      theme: LifeFlowTheme.lightTheme,
      home: MediaQuery(
        data: MediaQueryData(
          size: Size(width, 800),
          textScaler: TextScaler.linear(textScale),
        ),
        child: Scaffold(
          body: Center(
            child: SizedBox(width: width - 32, child: child),
          ),
        ),
      ),
    );

void main() {
  final colors = LifeFlowPalette.dashboardLight;
  setUpAll(loadRealisticFont);

  testWidgets('cycles through the tips and keeps the same height', (
    tester,
  ) async {
    await tester.pumpWidget(_host(HelpTipCard(colors: colors, onTap: () {})));
    await tester.pumpAndSettle();

    final height = tester.getSize(find.byType(HelpTipCard)).height;
    expect(find.text(kDashboardTips[0].$2), findsOneWidget);

    for (var i = 1; i <= kDashboardTips.length; i++) {
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
      final expected = kDashboardTips[i % kDashboardTips.length].$2;
      expect(find.text(expected), findsOneWidget, reason: 'tip $i');
      expect(tester.getSize(find.byType(HelpTipCard)).height, height);
    }
  });

  testWidgets('tapping opens help', (tester) async {
    var opened = 0;
    await tester.pumpWidget(
      _host(HelpTipCard(colors: colors, onTap: () => opened++)),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Make the most of LifeFlow'));
    await tester.pumpAndSettle();
    expect(opened, 1);
  });

  testWidgets('every tip fits on small phones with large text', (tester) async {
    for (final width in [320.0, 360.0]) {
      for (final scale in [1.0, 1.3]) {
        await tester.pumpWidget(
          _host(
            // Fresh card per size; a long interval so settling animations
            // can't push the timer to the next tip early.
            HelpTipCard(
              key: ValueKey('$width@$scale'),
              colors: colors,
              onTap: () {},
              interval: const Duration(seconds: 100),
            ),
            width: width,
            textScale: scale,
          ),
        );
        for (var i = 0; i < kDashboardTips.length; i++) {
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull, reason: '$width @ $scale');
          final tip = kDashboardTips[i].$2;
          final paragraph = tester.renderObject<RenderParagraph>(
            find.text(tip),
          );
          expect(
            paragraph.didExceedMaxLines,
            isFalse,
            reason: '"$tip" is cut off at $width @ $scale',
          );
          await tester.pump(const Duration(seconds: 100));
        }
      }
    }
  });
}
