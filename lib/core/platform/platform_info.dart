import 'package:flutter/foundation.dart';

/// Which phone the app is running on, in one place, so store names and
/// Android-only features follow the platform.
///
/// Apple rejects apps that mention other platforms ("Google Play",
/// "Android") or show switches that do nothing, so iPhone gets its own
/// wording and hides the Android-only shortcuts.
class PlatformInfo {
  PlatformInfo._();

  static bool get isIOS =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.iOS;

  /// Quick Add notification, Double Back Tap, the home-screen widget, the
  /// Quick Settings tile and per-channel notification sounds are built with
  /// Android code only.
  static bool get hasAndroidShortcuts =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  /// The store that sells Premium on this phone, as used mid-sentence
  /// ("billed through Google Play" / "billed through the App Store").
  static String get storeName => isIOS ? 'the App Store' : 'Google Play';

  /// The account purchases belong to.
  static String get storeAccount => isIOS ? 'Apple ID' : 'Google account';

  /// Where people cancel or change a subscription.
  static String get manageSubscriptionsUrl => isIOS
      ? 'https://apps.apple.com/account/subscriptions'
      : 'https://play.google.com/store/account/subscriptions';

  /// Manual path, shown if the link can't open.
  static String get manageSubscriptionsSteps => isIOS
      ? 'Open Settings > your name > Subscriptions.'
      : 'Open Google Play > Payments & subscriptions > Subscriptions.';
}
