/// Central configuration for Premium/Free tier limits and product IDs.
/// Change the limits here — they automatically apply across all screens.
class PremiumConfig {
  PremiumConfig._();

  // ── Free Tier Limits ───────────────────────────────────────────────────────
  static const int freeTransactionLimit = 100;
  static const int freeBillLimit = 10;
  static const int freeTaskLimit = 30;
  static const int freeRecurringLimit = 5;
  static const int freeAssetLimit = 2;

  // ── Trial ──────────────────────────────────────────────────────────────────
  static const int trialDays = 7;
  static const String trialStartKey = 'premium_trial_start_date';

  // ── RevenueCat ─────────────────────────────────────────────────────────────
  // Replace these with your actual keys from app.revenuecat.com
  static const String revenueCatAndroidKey = 'goog_VaEjyIGaVrxsjGvsTXFARLTJANr';
  static const String revenueCatIosKey = 'YOUR_REVENUECAT_IOS_KEY';

  // The entitlement identifier you create in RevenueCat dashboard
  static const String premiumEntitlementId = 'premium';

  // ── Product IDs ────────────────────────────────────────────────────────────
  // Must match exactly what you create in Google Play Console / App Store Connect
  static const String lifetimeProductId = 'lifeflow_premium_lifetime';
  static const String yearlyProductId = 'lifeflow_premium_yearly:03'; // base plan 03 = 12-month billing
  static const String monthlyProductId = 'lifeflow_premium_monthly:03';

  // ── Promo Codes ────────────────────────────────────────────────────────────
  // Key = code (compared in UPPERCASE), Value = days of access (null = lifetime).
  // Add or remove codes here and rebuild — removed codes are auto-revoked on next launch.
  static const Map<String, int?> promoCodes = {
    'LIFEFLOWBETA': 30,   // 30-day access for beta testers
    'TESTER90': 90,        // 90-day access for long-term testers
    'FOUNDER': null,       // Lifetime access for founders/special users
  };

  // ── Premium Features (for display in upgrade screen) ──────────────────────
  static const List<PremiumFeature> premiumFeatures = [
    PremiumFeature(
      icon: '♾️',
      title: 'Unlimited Everything',
      description: 'Unlimited transactions, bills, tasks, recurring & assets',
    ),
    PremiumFeature(
      icon: '💾',
      title: 'Backup & Restore',
      description: 'Keep your data safe with encrypted backups',
    ),
    PremiumFeature(
      icon: '📤',
      title: 'CSV Export',
      description: 'Export your data to spreadsheets anytime',
    ),
    PremiumFeature(
      icon: '🔄',
      title: 'Sync & Priority Support',
      description: 'Cloud sync (coming soon) + priority support',
    ),
  ];
}

class PremiumFeature {
  final String icon;
  final String title;
  final String description;

  const PremiumFeature({
    required this.icon,
    required this.title,
    required this.description,
  });
}
