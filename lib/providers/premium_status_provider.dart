import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../services/purchase_service.dart';

// ── Model ──────────────────────────────────────────────────────────────────

class PremiumStatus {
  final bool isPremium;
  final bool isInTrial;
  final int trialDaysLeft;

  const PremiumStatus({
    required this.isPremium,
    required this.isInTrial,
    required this.trialDaysLeft,
  });

  /// True when the user has full access (active Premium OR within trial period).
  bool get hasFullAccess => isPremium || isInTrial;

  /// For display: "Premium", "Trial (3 days left)", or "Free"
  String get statusLabel {
    if (isPremium) return 'Premium';
    if (isInTrial) return 'Trial ($trialDaysLeft day${trialDaysLeft == 1 ? '' : 's'} left)';
    return 'Free';
  }

  const PremiumStatus.free()
      : isPremium = false,
        isInTrial = false,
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
    return PremiumStatus(
      isPremium: isPremium,
      isInTrial: isInTrial,
      trialDaysLeft: daysLeft,
    );
  }

  /// Call this after a successful purchase or restore to refresh status.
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
