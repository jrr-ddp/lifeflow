import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lifeflow/features/settings/about_screen.dart';
import 'package:lifeflow/features/settings/legal_document_screen.dart';
import 'package:lifeflow/features/settings/privacy_policy_screen.dart';
import 'package:lifeflow/features/settings/terms_of_service_screen.dart';
import 'package:package_info_plus/package_info_plus.dart';

import 'helpers/test_helpers.dart';

String _allText(LegalDocument d) => [
  d.headline,
  for (final g in d.glance) g.$2,
  for (final s in d.sections) ...[s.title, ...s.body],
  d.footnote ?? '',
].join('\n');

void main() {
  setUp(
    () => PackageInfo.setMockInitialValues(
      appName: 'LifeFlow',
      packageName: 'com.watermelon.lifeflow',
      version: '2.3.4',
      buildNumber: '56',
      buildSignature: '',
    ),
  );

  group('legal documents', () {
    test('have a fixed last-updated date, not today', () {
      // The old screens printed DateTime.now(), so the date changed daily.
      expect(privacyPolicy.updated, DateTime(2026, 11, 14));
      expect(termsOfService.updated, DateTime(2026, 11, 14));
    });

    test('privacy policy names the services that receive data', () {
      final text = _allText(privacyPolicy);
      expect(text, contains('Crashlytics'));
      expect(text, contains('Firebase Analytics'));
      expect(text, contains('RevenueCat'));
      expect(text, contains('Google Play'));
    });

    test('privacy policy makes no claims the app does not meet', () {
      final text = _allText(privacyPolicy).toLowerCase();
      expect(text, isNot(contains('encrypted database')));
      expect(text, isNot(contains('encrypted at rest')));
      expect(text, isNot(contains('no third-party sharing')));
      expect(text, isNot(contains('camera')));
    });

    test('terms describe Premium, not a future Pro version', () {
      final text = _allText(termsOfService);
      expect(text, contains('Premium'));
      expect(text, isNot(contains('Pro Version')));
      expect(text, contains('United Arab Emirates'));
    });

    test('reading time is at least a minute', () {
      expect(privacyPolicy.readMinutes, greaterThanOrEqualTo(1));
      expect(termsOfService.readMinutes, greaterThanOrEqualTo(1));
    });
  });

  testWidgets('privacy policy shows hero, summary and every section', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 9000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(testApp(const PrivacyPolicyScreen()));
    await tester.pumpAndSettle();

    expect(find.text('PRIVACY POLICY'), findsOneWidget);
    expect(find.text('Updated 14 Nov 2026'), findsOneWidget);
    expect(find.text('In short'), findsOneWidget);
    for (var i = 0; i < privacyPolicy.sections.length; i++) {
      final title = privacyPolicy.sections[i].title;
      expect(find.text('${i + 1}. $title'), findsOneWidget);
    }
    expect(find.text('support@watermelon.team'), findsOneWidget);
  });

  testWidgets('a contents chip scrolls to its section', (tester) async {
    await tester.pumpWidget(testApp(const TermsOfServiceScreen()));
    await tester.pumpAndSettle();

    final last = termsOfService.sections.length;
    final heading = find.text('$last. ${termsOfService.sections.last.title}');
    final scrollable = tester.state<ScrollableState>(
      find.byType(Scrollable).first,
    );
    final chip = find.widgetWithText(ActionChip, 'Contact us');
    await tester.ensureVisible(chip);
    await tester.pumpAndSettle();
    final before = scrollable.position.pixels;

    await tester.tap(chip);
    await tester.pumpAndSettle();

    expect(scrollable.position.pixels, greaterThan(before + 500));
    final top = tester.getTopLeft(heading).dy;
    expect(top, lessThan(300));
  });

  testWidgets('About shows the version and opens the legal pages', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(testApp(const AboutScreen()));
    await tester.pumpAndSettle();

    expect(find.text('Version 2.3.4 (56)'), findsOneWidget);
    for (final label in [
      'Send feedback',
      'Report a bug',
      'Rate LifeFlow',
      'Share with a friend',
      'Website',
      'Open-source licences',
    ]) {
      expect(find.text(label), findsOneWidget, reason: label);
    }

    await tester.tap(find.text('Privacy Policy'));
    await tester.pumpAndSettle();
    expect(find.text('PRIVACY POLICY'), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Terms of Service'));
    await tester.pumpAndSettle();
    expect(find.text('TERMS OF SERVICE'), findsOneWidget);
  });
}
