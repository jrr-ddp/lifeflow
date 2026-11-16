import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lifeflow/features/settings/help_guides.dart';

import 'helpers/test_helpers.dart';

void main() {
  setUpAll(loadRealisticFont);

  test('every guide screenshot exists and every ring is inside it', () {
    for (final guide in visualGuides) {
      for (final step in guide.steps) {
        final where = '${guide.title} / ${step.title}';
        expect(File(step.asset).existsSync(), isTrue, reason: where);
        expect(step.spots, isNotEmpty, reason: where);
        for (final s in step.spots) {
          expect(s.left >= 0 && s.top >= 0, isTrue, reason: where);
          expect(s.left + s.width <= 1.0001, isTrue, reason: where);
          expect(s.top + s.height <= 1.0001, isTrue, reason: where);
        }
      }
    }
  });

  testWidgets('guide strip opens a guide', (tester) async {
    await tester.pumpWidget(
      testApp(
        const Scaffold(body: SingleChildScrollView(child: VisualGuidesStrip())),
      ),
    );
    await tester.pump();
    expect(find.text('Visual guides'), findsOneWidget);
    await tester.tap(find.text(visualGuides.first.title));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    expect(
      find.text('Step 1 of ${visualGuides.first.steps.length}'),
      findsOneWidget,
    );
  });

  for (final dark in [false, true]) {
    testWidgets('every step of every guide fits a small phone '
        '(${dark ? 'dark' : 'light'})', (tester) async {
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      for (final guide in visualGuides) {
        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData(
              brightness: dark ? Brightness.dark : Brightness.light,
            ),
            home: MediaQuery(
              data: const MediaQueryData(
                size: Size(320, 568),
                textScaler: TextScaler.linear(1.3),
              ),
              child: GuideScreen(key: ValueKey(guide.title), guide: guide),
            ),
          ),
        );
        for (var i = 0; i < guide.steps.length; i++) {
          await tester.pump(const Duration(milliseconds: 400));
          expect(
            tester.takeException(),
            isNull,
            reason: '${guide.title} step ${i + 1}',
          );
          expect(find.text(guide.steps[i].title), findsWidgets);
          final next = i == guide.steps.length - 1 ? 'Got it' : 'Next';
          if (i < guide.steps.length - 1) {
            await tester.tap(find.text(next));
            await tester.pump(const Duration(milliseconds: 100));
            await tester.pump(const Duration(milliseconds: 800));
          }
        }
      }
    });
  }
}
