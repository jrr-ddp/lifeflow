import 'dart:async';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:purchases_flutter/purchases_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../core/config/premium_config.dart';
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
    if (isInTrial) {
      return 'Trial ($trialDaysLeft day${trialDaysLeft == 1 ? '' : 's'} left)';
    }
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

class PremiumStatusNotifier extends AsyncNotifier<PremiumStatus>
    with WidgetsBindingObserver {
  bool _disposed = false;
  bool _building = true;
  int _revision = 0;
  Timer? _expiryTimer;
  bool _foreground = true;

  @override
  Future<PremiumStatus> build() async {
    _disposed = false;
    _building = true;
    final binding = WidgetsBinding.instance;
    _foreground =
        binding.lifecycleState == null ||
        binding.lifecycleState == AppLifecycleState.resumed;
    binding.addObserver(this);
    Purchases.addCustomerInfoUpdateListener(_onCustomerInfo);
    ref.onDispose(() {
      _disposed = true;
      _revision++;
      _expiryTimer?.cancel();
      binding.removeObserver(this);
      Purchases.removeCustomerInfoUpdateListener(_onCustomerInfo);
    });
    try {
      final info = await PurchaseService.instance.getCustomerInfo();
      final status = await _fetch(customerInfo: info);
      if (!_disposed) {
        _scheduleExpiryRefresh(info);
        await _writeCache(status);
      }
      return status;
    } finally {
      _building = false;
    }
  }

  void _onCustomerInfo(CustomerInfo info) {
    if (_disposed || _building) return;
    // Avoid changing Riverpod state during an SDK callback/build frame.
    Future.microtask(() {
      if (!_disposed) unawaited(refresh(customerInfo: info));
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _foreground = state == AppLifecycleState.resumed;
    if (!_foreground) {
      _expiryTimer?.cancel();
    } else if (!_building && !_disposed) {
      unawaited(refresh(forceRefresh: true));
    }
  }

  void _scheduleExpiryRefresh(CustomerInfo info) {
    _expiryTimer?.cancel();
    if (!_foreground || _disposed) return;
    final entitlement =
        info.entitlements.active[PremiumConfig.premiumEntitlementId];
    if (entitlement == null) return;
    final date = entitlement.expirationDate;
    final expiry = date == null ? null : DateTime.tryParse(date);
    if (expiry == null) return; // Lifetime purchases have no expiry.
    final remaining =
        expiry.difference(DateTime.now()) + const Duration(seconds: 2);
    // Bound retries if the store has not reported a renewal yet.
    final delay = remaining < const Duration(seconds: 30)
        ? const Duration(seconds: 30)
        : remaining;
    _expiryTimer = Timer(delay, () {
      if (!_disposed && _foreground) {
        unawaited(refresh(forceRefresh: true));
      }
    });
  }

  Future<PremiumStatus> _fetch({required CustomerInfo customerInfo}) async {
    final service = PurchaseService.instance;
    final isPremium = service.hasPremium(customerInfo);
    final daysLeft = await service.trialDaysLeft;
    final isInTrial = !isPremium && daysLeft > 0;
    final isPromoActive = await PromoCodeService.instance.isActive;
    final status = PremiumStatus(
      isPremium: isPremium,
      isInTrial: isInTrial,
      isPromoActive: isPromoActive,
      trialDaysLeft: daysLeft,
    );

    return status;
  }

  Future<void> _writeCache(PremiumStatus status) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(cachedHasFullAccessKey, status.hasFullAccess);
    } catch (error) {
      debugPrint('Premium status cache write failed: $error');
    }
  }

  /// Purchase/restore callers supply their result without a second SDK fetch.
  Future<void> refresh({
    CustomerInfo? customerInfo,
    bool forceRefresh = false,
  }) async {
    if (_disposed) return;
    final revision = ++_revision;
    try {
      final info =
          customerInfo ??
          await PurchaseService.instance.getCustomerInfo(
            forceRefresh: forceRefresh,
          );
      final status = await _fetch(customerInfo: info);
      if (_disposed || revision != _revision) return;
      state = AsyncData(status);
      _scheduleExpiryRefresh(info);
      await _writeCache(status);
    } catch (error, stackTrace) {
      if (_disposed || revision != _revision) return;
      debugPrint('Premium status refresh failed: $error');
      // A network/SDK error is not proof that a paid entitlement expired.
      if (!state.hasValue) state = AsyncError(error, stackTrace);
    }
  }
}

// ── Provider ───────────────────────────────────────────────────────────────

final premiumStatusProvider =
    AsyncNotifierProvider<PremiumStatusNotifier, PremiumStatus>(
      PremiumStatusNotifier.new,
    );
