// Runs as an iPhone. Apple rejects an iPhone build that names another
// platform ("Android", "Google Play") or shows Android-only features, and
// App Store product IDs can't use Google Play's "id:base-plan" form.
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lifeflow/core/config/app_links_config.dart';
import 'package:lifeflow/core/config/premium_config.dart';
import 'package:lifeflow/core/platform/platform_info.dart';
import 'package:lifeflow/features/settings/help_guides.dart';
import 'package:lifeflow/features/settings/legal_document_screen.dart';
import 'package:lifeflow/features/settings/privacy_policy_screen.dart';
import 'package:lifeflow/features/settings/terms_of_service_screen.dart';

String _allText(LegalDocument d) => [
  d.kicker,
  d.title,
  d.headline,
  ...d.glance.map((g) => g.$2),
  for (final s in d.sections) ...[s.title, ...s.body],
  d.footnote ?? '',
].join('\n');

void main() {
  // Set before anything reads the legal documents: they are built once, on
  // first use, for the platform the app runs on.
  setUp(() => debugDefaultTargetPlatformOverride = TargetPlatform.iOS);
  tearDown(() => debugDefaultTargetPlatformOverride = null);

  test('iPhone uses the App Store product IDs', () {
    expect(PremiumConfig.yearlyProductId, 'lifeflow_premium_yearly');
    expect(PremiumConfig.monthlyProductId, 'lifeflow_premium_monthly');
    expect(PremiumConfig.lifetimeProductId, 'lifeflow_premium_lifetime');
    for (final id in [
      PremiumConfig.yearlyProductId,
      PremiumConfig.monthlyProductId,
      PremiumConfig.lifetimeProductId,
    ]) {
      expect(id, isNot(contains(':')));
    }
  });

  test('iPhone hides the Android-only shortcuts', () {
    expect(PlatformInfo.isIOS, isTrue);
    expect(PlatformInfo.hasAndroidShortcuts, isFalse);
    // The home-screen widget guide uses Android home-screen screenshots.
    expect(platformVisualGuides.any((g) => g.androidOnly), isFalse);
    expect(
      platformVisualGuides.length,
      visualGuides.where((g) => !g.androidOnly).length,
    );
  });

  test('iPhone text never names Android or Google Play', () {
    final texts = {
      'privacy policy': _allText(privacyPolicy),
      'terms': _allText(termsOfService),
      'share message': AppLinksConfig.getShareMessage(),
      'manage subscriptions': PlatformInfo.manageSubscriptionsSteps,
      'store name': PlatformInfo.storeName,
    };
    texts.forEach((name, text) {
      for (final word in ['Android', 'Google Play', 'Play Store']) {
        expect(text, isNot(contains(word)), reason: '$name mentions $word');
      }
    });
  });

  test('iPhone hides store links until the App Store ID is set', () {
    expect(
      AppLinksConfig.canLinkToStore,
      AppLinksConfig.hasAppStoreId,
      reason: 'Rate / Share must not open a store page that does not exist',
    );
    expect(
      AppLinksConfig.currentStoreUrl,
      startsWith('https://apps.apple.com/'),
    );
  });
}
