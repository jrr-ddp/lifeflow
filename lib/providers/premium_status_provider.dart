import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/promo_code_service.dart';
import '../services/purchase_service.dart';

/// Cache key for [PremiumStatus.hasFullAccess], written whenever the real
/// status resolves. Lets lightweight surfaces (e.g. the quick-add widget
/// entry point, which doesn't initialize RevenueCat) read a fast, offline
/// approximation instead of hitting the network. Missing key = fail open.
const String cachedHasFullAccessKey = 'cached_has_full_access';

// ── Model ──────────────────────────────────────────────────────────────────

class PremiumStatus {
  final bool isPremium;
  final bool isInTrial;
  final bool isPromoActive;
  final int trialDaysLeft;

  const PremiumStatus({
    required this.isPremium,
    required this.isInTrial,
    required this.isPromoActive,
    required this.trialDaysLeft,
  });

  /// True when the user has full access (paid Premium, active trial, or valid promo).
  bool get hasFullAccess => isPremium || isInTrial || isPromoActive;

  /// For display: "Premium", "Trial (3 days left)", "Promo Active", or "Free"
  String get statusLabel {
    if (isPremium) return 'Premium';
    if (isInTrial) return 'Trial ($trialDaysLeft day${trialDaysLeft == 1 ? '' : 's'} left)';
    if (isPromoActive) return 'Promo Active';
    return 'Free';
  }

  const PremiumStatus.free()
      : isPremium = false,
        isInTrial = false,
        isPromoActive = false,
        trialDaysLeft = 0;
}

// ── Notifier ───────────────────────────────────────────────────────────────

class PremiumStatusNotifier extends AsyncNotifier<PremiumStatus> {
  @override
  Future<PremiumStatus> build() => _fetch();

  Future<PremiumStatus> _fetch() async {
    final service = PurchaseService.instance;
    final isPremium = await service.isPremium;
    final isInTrial = await service.isInTrial;
    final daysLeft = await service.trialDaysLeft;
    final isPromoActive = await PromoCodeService.instance.isActive;
    final status = PremiumStatus(
      isPremium: isPremium,
      isInTrial: isInTrial,
      isPromoActive: isPromoActive,
      trialDaysLeft: daysLeft,
    );

    // Write-through cache for surfaces that can't afford a full RevenueCat
    // round-trip (e.g. the quick-add widget's lightweight engine).
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(cachedHasFullAccessKey, status.hasFullAccess);

    return status;
  }

  /// Call this after a successful purchase, restore, or promo activation.
  Future<void> refresh() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(_fetch);
  }
}

// ── Provider ───────────────────────────────────────────────────────────────

final premiumStatusProvider =
    AsyncNotifierProvider<PremiumStatusNotifier, PremiumStatus>(
  PremiumStatusNotifier.new,
);
