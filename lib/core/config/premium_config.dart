import '../platform/platform_info.dart';

/// Central configuration for Premium/Free tier limits and product IDs.
/// Change the limits here — they automatically apply across all screens.
///
/// PRICING STRATEGY (Updated 2026):
/// ═════════════════════════════════════════════════════════════════════════════
///
/// LAUNCH PRICING (First 30 days - 50% Off Founding Member Special):
/// • Monthly:   AED 7.99   (Regular: AED 14.99)
/// • Yearly:    AED 49.99  (Regular: AED 89.99) ← Save 47%
/// • Lifetime:  AED 99.99  (Regular: AED 199.99) ← Best Value! Pay once, use forever
///
/// REGULAR PRICING (After launch period):
/// • Monthly:   AED 14.99  (AED 0.50/day)
/// • Yearly:    AED 89.99  (AED 7.50/month) ← Save 50% vs monthly
/// • Lifetime:  AED 199.99 (AED 17/month for 1st year)
///
/// WHY THESE PRICES?
/// ✓ Competitive with MoneyLover ($4.99-$99.99), Wallet by BB ($5.99-$99.99)
/// ✓ Premium positioning (not cheap, not expensive)
/// ✓ Lifetime is anchor that makes yearly look cheap
/// ✓ Sustainable revenue model
/// ✓ 30-day "Founding Access" trial converts at 5-10% rate
///
/// IMPLEMENTATION IN REVENUCAT:
/// 1. Go to: https://app.revenuecat.com/
/// 2. Create products with these IDs (MUST match below):
///    - lifeflow_premium_monthly:03 → AED 14.99 (or 7.99 for launch)
///    - lifeflow_premium_yearly:03  → AED 89.99 (or 49.99 for launch)
///    - lifeflow_premium_lifetime   → AED 199.99 (or 99.99 for launch)
/// 3. Configure prices for both Android (Google Play) and iOS (App Store)
/// 4. Set up entitlement "premium" that these products grant
/// 5. trialDays below (30) drives the in-app "Founding Access" trial —
///    it's tracked locally, not via a RevenueCat trial on the product
///
/// PROMO CODE STRATEGY:
/// • No lifetime codes (removed 16 Nov 2026); one-off gifts → Google Play promo codes
/// • BETA codes: up to 90 days for testers
/// • Seasonal: one code per campaign with a date window (e.g. XMAS2026)
/// • Always on: WELCOME30, COMEBACK30. See the Promo Codes section for rules
///
/// CONVERSION PSYCHOLOGY:
/// • Show yearly savings: "Save 50% vs Monthly!"
/// • Anchor lifetime: Makes yearly seem like bargain
/// • Social proof: "Join 10,000+ users!"
/// • FOMO: "Limited time launch offer!"
/// • Loss aversion: "Don't pay monthly forever!"
/// ═════════════════════════════════════════════════════════════════════════════
class PremiumConfig {
  PremiumConfig._();

  // ── Free Tier Limits (Sept 2026 relaunch) ──────────────────────────────────
  // Transactions, bills and tasks are intentionally uncapped — the daily
  // logging loop stays free forever so a new user can fully explore the app.
  // Premium sells access to more accounts/assets/automation and to the
  // power features below (reports, export, backup, custom categories,
  // transfers), not to the ability to use the app at all.
  static const int freeRecurringLimit = 5; // Limited recurring transactions
  static const int freeAccountLimit =
      2; // e.g. one bank + one credit card; 3+ drives the multi-account upgrade
  static const int freeAssetLimit = 3; // Basic assets

  // ── Trial ──────────────────────────────────────────────────────────────────
  // "Founding Access": every new install gets full Premium for 30 days,
  // shown clearly in-app (not a silent clock), then falls back to the free
  // tier above rather than a hard cliff.
  static const int trialDays = 30;
  static const String trialStartKey = 'premium_trial_start_date';

  // ── RevenueCat ─────────────────────────────────────────────────────────────
  // Replace these with your actual keys from app.revenuecat.com
  static const String revenueCatAndroidKey = 'goog_VaEjyIGaVrxsjGvsTXFARLTJANr';
  // RevenueCat → Project → Apps → LifeFlow (App Store) → Public API key.
  // Empty = purchases are unavailable on iPhone (the app still runs).
  static const String revenueCatIosKey = '';

  // The entitlement identifier you create in RevenueCat dashboard
  static const String premiumEntitlementId = 'premium';

  // ── Product IDs ────────────────────────────────────────────────────────────
  // Must match exactly what you create in Google Play Console / App Store
  // Connect. Google Play names a subscription by "id:base-plan"; Apple
  // product IDs can't contain ":", so the App Store has its own IDs.
  static const String lifetimeProductId = 'lifeflow_premium_lifetime';
  static String get yearlyProductId => PlatformInfo.isIOS
      ? 'lifeflow_premium_yearly'
      : 'lifeflow_premium_yearly:03'; // base plan 03 = 12-month billing
  static String get monthlyProductId => PlatformInfo.isIOS
      ? 'lifeflow_premium_monthly'
      : 'lifeflow_premium_monthly:03';

  // ── Promo Codes ────────────────────────────────────────────────────────────
  // In-app codes: typed on the paywall, checked on the phone (RevenueCat never
  // sees them). Rules (16 Nov 2026):
  // • Every code is timed, at most [maxPromoDays]. No lifetime codes — they sit
  //   in the app as plain text, so anyone could read or guess one.
  // • Each code works once per phone.
  // • Seasonal codes only work inside their date window (inclusive, phone's
  //   local date). Outside it the paywall says "starts on …" / "has ended".
  // • To stop offering a code, move it to [retiredCodes] — never just delete
  //   it, or people using it right now lose Premium on update.
  // • One-person gifts (testers, reviewers, family) → Google Play promo codes
  //   (redeemed in Google Play's payment window → Redeem code; Play won't open
  //   its Redeem screen from another app, and the web page refuses app codes)
  //   (Play Console → Promo codes), redeemed from the paywall link.
  static const int maxPromoDays = 90;
  static const Map<String, PromoOffer> promoCodes = {
    // Always on
    'WELCOME30': PromoOffer(30),
    'COMEBACK30': PromoOffer(30),
    'LIFEFLOWBETA': PromoOffer(90), // testers
    // Seasonal campaigns (ads / social posts)
    'BLACKFRIDAY2026': PromoOffer(30, from: 20261120, until: 20261202),
    'XMAS2026': PromoOffer(30, from: 20261215, until: 20270105),
    'NEWYEAR2027': PromoOffer(30, from: 20261226, until: 20270131),
    'RAMADAN2027': PromoOffer(30, from: 20270201, until: 20270315),
  };

  // Codes that can no longer be entered. Anyone who activated one before keeps
  // it until the end date they were given (or for good, for the old lifetime
  // codes FOUNDER / EARLYBIRD / AMBASSADOR, which were stored without one).
  static const Set<String> retiredCodes = {
    'FOUNDER', 'EARLYBIRD', 'AMBASSADOR', //
    'TESTER90', 'BETAFAMILY', 'WELCOME60', 'COMEBACK60', //
    'NEWYEAR2026', 'RAMADAN2026', 'EID2026', 'SUMMER', //
    'BLACKFRIDAY', 'CYBERSUNDAY', 'XMAS', //
    'STUDENT', 'TEACHER', 'NONPROFIT', 'FAMILY', //
    'FRIENDREF', 'REFER10PLUS', //
    'BIRTHDAY', 'ANNIVERSARY', 'FEEDBACK', 'SOCIAL',
  };

  // ── Premium Features (for display in upgrade screen) ──────────────────────
  // These are displayed in the upgrade/paywall screen to showcase value
  // Organize by benefit category, not by feature complexity
  static const List<PremiumFeature> premiumFeatures = [
    // CORE BENEFITS
    PremiumFeature(
      icon: '💰',
      title: 'Unlimited Accounts & Assets',
      description:
          'Go beyond 2 accounts and 3 tracked assets, and unlock unlimited recurring transactions',
      category: 'core',
    ),
    PremiumFeature(
      icon: '🔄',
      title: 'Account Transfers',
      description: 'Transfer money between your accounts instantly',
      category: 'core',
    ),

    // SMART FEATURES
    PremiumFeature(
      icon: '📊',
      title: 'Advanced Reports & Analytics',
      description: 'Detailed spending trends, forecasts & insights',
      category: 'smart',
    ),
    PremiumFeature(
      icon: '🔗',
      title: 'Smart Automation',
      description: 'Auto-convert bills to transactions, recurring setup',
      category: 'smart',
    ),
    PremiumFeature(
      icon: '🎯',
      title: 'Custom Categories & Tags',
      description: 'Organize expenses with unlimited custom categories',
      category: 'smart',
    ),

    // DATA & SECURITY
    PremiumFeature(
      icon: '💾',
      title: 'Backup & Restore',
      description: 'Keep your data safe with encrypted local backups',
      category: 'data',
    ),
    PremiumFeature(
      icon: '📤',
      title: 'CSV Export',
      description: 'Export your data to spreadsheets for analysis',
      category: 'data',
    ),

    // SUPPORT & EXTRAS
    PremiumFeature(
      icon: '⚡',
      title: 'Priority Support',
      description: 'Get help faster with priority email support',
      category: 'support',
    ),
    PremiumFeature(
      icon: '🚀',
      title: 'Early Access to New Features',
      description: 'Try new features before general release',
      category: 'support',
    ),
  ];
}

class PremiumFeature {
  final String icon;
  final String title;
  final String description;
  final String category; // 'core', 'smart', 'data', 'support'

  const PremiumFeature({
    required this.icon,
    required this.title,
    required this.description,
    this.category = 'core',
  });
}

/// One in-app promo code: how many days of Premium it gives and, for
/// seasonal codes, the dates it can be entered (yyyymmdd, inclusive).
class PromoOffer {
  final int days;
  final int? from;
  final int? until;
  const PromoOffer(this.days, {this.from, this.until});

  static int _ymd(DateTime d) => d.year * 10000 + d.month * 100 + d.day;

  static DateTime _date(int ymd) =>
      DateTime(ymd ~/ 10000, ymd ~/ 100 % 100, ymd % 100);

  bool notStartedOn(DateTime now) => from != null && _ymd(now) < from!;
  bool endedOn(DateTime now) => until != null && _ymd(now) > until!;

  DateTime? get startDate => from == null ? null : _date(from!);
  DateTime? get endDate => until == null ? null : _date(until!);
}
