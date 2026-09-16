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
/// • FOUNDER/EARLYBIRD: Lifetime for special users
/// • BETA codes: 90-365 days for testers
/// • Seasonal: New Year, Ramadan, EID, Black Friday, etc.
/// • Community: Student, Teacher, Nonprofit discounts
/// • Growth: Referral and re-engagement codes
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
  // Android-only for now — fill this in once iOS development starts.
  static const String revenueCatIosKey = '';

  // The entitlement identifier you create in RevenueCat dashboard
  static const String premiumEntitlementId = 'premium';

  // ── Product IDs ────────────────────────────────────────────────────────────
  // Must match exactly what you create in Google Play Console / App Store Connect
  static const String lifetimeProductId = 'lifeflow_premium_lifetime';
  static const String yearlyProductId =
      'lifeflow_premium_yearly:03'; // base plan 03 = 12-month billing
  static const String monthlyProductId = 'lifeflow_premium_monthly:03';

  // ── Promo Codes ────────────────────────────────────────────────────────────
  // Key = code (compared in UPPERCASE), Value = days of access (null = lifetime).
  // Add or remove codes here and rebuild — removed codes are auto-revoked on next launch.
  //
  // STRATEGY NOTES:
  // - FOUNDER: Lifetime for special supporters (keep indefinite)
  // - BETA codes: For testing & early access (90-180 days)
  // - Seasonal: Limited-time offers (New Year, Ramadan, EID, etc.)
  // - Community: Student, referral, nonprofit discounts
  // - Growth: Comeback codes for re-engagement
  static const Map<String, int?> promoCodes = {
    // ── CORE: Founder & Beta Programs ──────────────────────────────────────
    'FOUNDER': null, // Lifetime access for founders/special users
    'EARLYBIRD': null, // Lifetime for early adopters
    // ── BETA: Extended Trial for Testers ───────────────────────────────────
    'LIFEFLOWBETA': 90, // 90-day access (extended from 30 for beta testers)
    'TESTER90': 180, // 180-day access (extended from 90 for long-term testers)
    'BETAFAMILY': 365, // 1-year access for beta family/friends
    // ── ENGAGEMENT: Acquisition & Re-engagement ────────────────────────────
    'WELCOME30': 30, // 30-day welcome for new users
    'WELCOME60': 60, // 60-day welcome bonus
    'COMEBACK30': 30, // Re-engagement for churned users
    'COMEBACK60': 60, // Stronger re-engagement offer
    // ── SEASONAL: Time-Limited Offers ──────────────────────────────────────
    'NEWYEAR2026': 30, // New Year special (Jan 1-31)
    'NEWYEAR2027': 30, // New Year 2027
    'RAMADAN2026': 30, // Ramadan offer (Mar 1-15, 2026)
    'EID2026': 30, // Eid celebration (Apr 1-15, 2026)
    'SUMMER': 30, // Summer offer (Jun-Aug)
    'BLACKFRIDAY': 60, // Black Friday (Nov 24-Dec 1)
    'CYBERSUNDAY': 60, // Cyber Sunday (Dec 2-8)
    'XMAS': 30, // Christmas offer (Dec 20-31)
    // ── COMMUNITY: Special Groups ──────────────────────────────────────────
    'STUDENT': 180, // 6-month discount for verified students
    'TEACHER': 180, // 6-month discount for teachers
    'NONPROFIT': 365, // 1-year discount for nonprofits
    'FAMILY': 90, // 90 days for family groups
    // ── REFERRAL: Growth Programs ──────────────────────────────────────────
    'FRIENDREF': 30, // 30-day referral bonus
    'REFER10PLUS': 60, // 60 days for referring 10+ friends
    'AMBASSADOR': null, // Lifetime for brand ambassadors
    // ── SPECIAL: Limited Opportunities ───────────────────────────────────────
    'BIRTHDAY': 30, // Birthday month discount
    'ANNIVERSARY': 90, // Anniversary celebration
    'FEEDBACK': 30, // For user feedback/surveys
    'SOCIAL': 14, // For social media shares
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
