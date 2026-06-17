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
/// ✓ 7-day free trial converts at 5-10% rate
///
/// IMPLEMENTATION IN REVENUCAT:
/// 1. Go to: https://app.revenuecat.com/
/// 2. Create products with these IDs (MUST match below):
///    - lifeflow_premium_monthly:03 → AED 14.99 (or 7.99 for launch)
///    - lifeflow_premium_yearly:03  → AED 89.99 (or 49.99 for launch)
///    - lifeflow_premium_lifetime   → AED 199.99 (or 99.99 for launch)
/// 3. Configure prices for both Android (Google Play) and iOS (App Store)
/// 4. Set up entitlement "premium" that these products grant
/// 5. Enable 7-day free trial on subscription products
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

  // ── Free Tier Limits (Updated per Pricing Document) ───────────────────────
  // These limits encourage users to upgrade while still providing value
  static const int freeTransactionLimit =
      50; // Document recommends max 50/month
  static const int freeBillLimit = 5; // Basic bills (no auto-create)
  static const int freeTaskLimit = 20; // Basic tasks (no recurring)
  static const int freeRecurringLimit = 3; // Limited recurring transactions
  static const int freeAccountLimit =
      1; // Single account only (drive multi-account upgrade)
  static const int freeAssetLimit = 2; // Basic assets

  // Cumulative limits for demo effect
  static const bool freeShowMultiCurrencyTease = false; // Tease feature, locked
  static const bool freeAllowTransfers = false; // Locked until premium
  static const bool freeAllowAdvancedReports = false; // Locked until premium
  static const bool freeAllowCustomCategories = false; // Locked until premium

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
      icon: '♾️',
      title: 'Unlimited Everything',
      description:
          'Unlimited transactions, bills, tasks, recurring entries & assets',
      category: 'core',
    ),
    PremiumFeature(
      icon: '💰',
      title: 'Multi-Account & Multi-Currency',
      description: 'Manage unlimited accounts & track in different currencies',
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
