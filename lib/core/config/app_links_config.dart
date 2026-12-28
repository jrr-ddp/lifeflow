import '../platform/platform_info.dart';

class AppLinksConfig {
  // ═════════════════════════════════════════════════════════════════════════
  // ANDROID - Google Play Store
  // ═════════════════════════════════════════════════════════════════════════

  /// App store links configuration
  /// Manage URLs for different build phases: internal testing vs production
  /// Update these values when transitioning to production

  /// The actual app package ID from build.gradle
  static const String appPackageId = 'com.watermelon.lifeflow';

  /// Production Play Store URL - Use when app is published
  static const String playStoreUrlProduction =
      'https://play.google.com/store/apps/details?id=com.watermelon.lifeflow';

  /// Current Play Store URL (update based on build phase)
  /// FOR INTERNAL TESTING: Use above production URL (it's now correct)
  /// Alternatively, link to your developer console link during beta testing
  static const String playStoreUrl = playStoreUrlProduction;

  // ═════════════════════════════════════════════════════════════════════════
  // iOS - Apple App Store
  // ═════════════════════════════════════════════════════════════════════════

  /// App Store ID - MUST BE SET before iOS launch
  /// 1. Submit app to TestFlight first
  /// 2. Once approved for App Store, you'll get your numeric app ID
  /// 3. Update this value with the real ID
  /// Format: numeric ID from App Store Connect
  /// (App Store Connect → the app → App Information → Apple ID).
  static const String appStoreId = '0000000000';

  /// False until [appStoreId] holds the real ID. Until then iPhone hides
  /// Rate / Share / Copy link, which would open a page that doesn't exist.
  static const bool hasAppStoreId = appStoreId != '0000000000';

  /// Production App Store URL - Use when app is published
  static const String appStoreUrlProduction =
      'https://apps.apple.com/app/lifeflow/id$appStoreId';

  /// Current App Store URL (update based on build phase)
  static const String appStoreUrl = appStoreUrlProduction;

  /// Opens the App Store straight at "Write a Review".
  static const String appStoreReviewUrl = '$appStoreUrl?action=write-review';

  /// The store page for the phone the app is running on.
  static String get currentStoreUrl =>
      PlatformInfo.isIOS ? appStoreUrl : playStoreUrl;

  /// Whether Rate / Share / Copy link can point at a real store page.
  static bool get canLinkToStore => !PlatformInfo.isIOS || hasAppStoreId;

  // ═════════════════════════════════════════════════════════════════════════
  // WEB
  // ═════════════════════════════════════════════════════════════════════════

  static const String websiteUrl =
      'https://play.google.com/store/apps/details?id=com.watermelon.lifeflow';
  static const String privacyPolicyUrl =
      'https://watermelon.team/lifeflow/privacy';
  static const String termsOfServiceUrl =
      'https://watermelon.team/lifeflow/terms';

  // ═════════════════════════════════════════════════════════════════════════
  // HELPER METHODS
  // ═════════════════════════════════════════════════════════════════════════

  /// Get the appropriate store URL based on current platform
  /// Note: The share message manually specifies both URLs, but this is useful
  /// for "Rate App" buttons that detect the current platform
  static String getStoreUrl({required bool isIOS}) {
    return isIOS ? appStoreUrl : playStoreUrl;
  }

  /// Generate share message with the store link for this phone. (An iPhone
  /// build must not mention Android or Google Play.)
  static String getShareMessage() {
    final download = PlatformInfo.isIOS
        ? 'iPhone: $appStoreUrl'
        : 'Android: $playStoreUrl';
    return '''Check out LifeFlow - Your Personal Life Manager!

Track expenses, bills, tasks, services all in one app. Stay organized and never miss a payment or deadline.

Download now:
$download

#LifeFlow #PersonalFinance #Productivity''';
  }

  // ═════════════════════════════════════════════════════════════════════════
  // PRODUCTION LAUNCH NOTES
  // ═════════════════════════════════════════════════════════════════════════
  //
  // ANDROID LAUNCH (com.watermelon.lifeflow):
  // ✅ Already configured with correct package ID
  // ✅ playStoreUrl points to production (or internal testing app)
  // ⚠️  Before launch, ensure:
  //    - App listing is complete on Play Console
  //    - Privacy policy is live at https://watermelon.team/lifeflow/privacy
  //    - Screenshots and description are uploaded
  //    - RevenueCat Android key is active and tested
  //
  // iOS LAUNCH:
  // ⚠️  BEFORE SUBMISSION:
  //    1. Get the numeric app ID from App Store Connect after creating the app
  //    2. Update appStoreId with real ID (e.g., "1234567890")
  //    3. Update appStoreUrl: change id0000000000 to your real ID
  //    4. Update RevenueCat iOS key in premium_config.dart
  //    5. Test with iOS TestFlight
  //
  // TRANSITIONING FROM INTERNAL TESTING:
  // 1. Ensure Play Store listing is ready
  // 2. Test with real purchase keys (RevenueCat production)
  // 3. All promo codes validated
  // 4. Share/Rate buttons tested on both Android and iOS
  // 5. Privacy policy and ToS are finalized
}
