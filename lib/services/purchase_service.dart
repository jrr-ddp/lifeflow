import 'package:flutter/foundation.dart';
import 'package:purchases_flutter/purchases_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../core/config/premium_config.dart';

/// Prevents opening checkout when this customer already owns active access.
class ActivePremiumPurchaseException implements Exception {
  final CustomerInfo customerInfo;
  const ActivePremiumPurchaseException(this.customerInfo);

  @override
  String toString() =>
      'Premium is already active. Manage your existing subscription.';
}

/// Wraps RevenueCat SDK. Call [init] once in bootstrap.
/// All other code should read Premium status via [premiumStatusProvider].
class PurchaseService {
  PurchaseService._();
  static final PurchaseService instance = PurchaseService._();

  bool _initialized = false;
  Future<void>? _initializing;
  bool _purchaseInProgress = false;

  // ── Init ───────────────────────────────────────────────────────────────────

  Future<void> init() async {
    if (_initialized) return;
    final pending = _initializing;
    if (pending != null) return pending;
    final operation = _initialize();
    _initializing = operation;
    try {
      await operation;
    } finally {
      _initializing = null;
    }
  }

  Future<void> _initialize() async {
    try {
      await Purchases.setLogLevel(kDebugMode ? LogLevel.debug : LogLevel.error);

      final config = PurchasesConfiguration(
        defaultTargetPlatform == TargetPlatform.android
            ? PremiumConfig.revenueCatAndroidKey
            : PremiumConfig.revenueCatIosKey,
      );
      await Purchases.configure(config);

      // Record trial start date on very first launch
      final prefs = await SharedPreferences.getInstance();
      if (!prefs.containsKey(PremiumConfig.trialStartKey)) {
        await prefs.setString(
          PremiumConfig.trialStartKey,
          DateTime.now().toIso8601String(),
        );
        debugPrint('✅ Premium trial started');
      }

      _initialized = true;
      debugPrint('✅ PurchaseService initialized');
    } catch (e) {
      debugPrint('❌ PurchaseService init failed: $e');
    }
  }

  // ── Status ─────────────────────────────────────────────────────────────────

  Future<void> _ensureInitialized() async {
    await init();
    if (!_initialized) {
      throw StateError('Purchases are unavailable. Please try again.');
    }
  }

  bool hasPremium(CustomerInfo info) =>
      info.entitlements.active.containsKey(PremiumConfig.premiumEntitlementId);

  /// Local free trials and local promo codes do not block buying Premium.
  bool hasExistingPurchase(CustomerInfo info) =>
      hasPremium(info) || info.activeSubscriptions.isNotEmpty;

  /// Check again at checkout, even if the paywall displayed an older status.
  Future<void> ensureCanPurchase() async {
    await _ensureInitialized();
    // Re-link current store purchases after a reinstall/new anonymous ID.
    // This is a user-initiated checkout check, not automatic restore prompts.
    await Purchases.syncPurchases();
    final info = await getCustomerInfo(forceRefresh: true);
    if (hasExistingPurchase(info)) {
      throw ActivePremiumPurchaseException(info);
    }
  }

  /// Errors must remain errors, rather than being interpreted as Free Plan.
  Future<CustomerInfo> getCustomerInfo({bool forceRefresh = false}) async {
    await _ensureInitialized();
    if (forceRefresh) {
      await Purchases.invalidateCustomerInfoCache();
    }
    return Purchases.getCustomerInfo();
  }

  Future<bool> get isPremium async {
    return hasPremium(await getCustomerInfo());
  }

  Future<bool> get isInTrial async {
    if (await isPremium) return false;
    final prefs = await SharedPreferences.getInstance();
    final startStr = prefs.getString(PremiumConfig.trialStartKey);
    if (startStr == null) return false;
    final elapsed = DateTime.now().difference(DateTime.parse(startStr)).inDays;
    return elapsed < PremiumConfig.trialDays;
  }

  Future<int> get trialDaysLeft async {
    final prefs = await SharedPreferences.getInstance();
    final startStr = prefs.getString(PremiumConfig.trialStartKey);
    if (startStr == null) return 0;
    final elapsed = DateTime.now().difference(DateTime.parse(startStr)).inDays;
    return (PremiumConfig.trialDays - elapsed).clamp(
      0,
      PremiumConfig.trialDays,
    );
  }

  // ── Products ───────────────────────────────────────────────────────────────

  Future<List<StoreProduct>> getProducts() async {
    try {
      await _ensureInitialized();
      // Try Offerings first (RevenueCat recommended — handles base plan IDs automatically)
      final offerings = await Purchases.getOfferings();
      final current = offerings.current;
      if (current != null && current.availablePackages.isNotEmpty) {
        debugPrint(
          '✅ Loaded ${current.availablePackages.length} packages from offering',
        );
        return current.availablePackages.map((p) => p.storeProduct).toList();
      }
      debugPrint(
        '⚠️ No packages in current offering, falling back to getProducts()',
      );
      // Fallback: fetch by subscription ID (without base plan suffix)
      return await Purchases.getProducts([
        PremiumConfig.lifetimeProductId, // one-time purchase
        'lifeflow_premium_yearly', // subscription ID only
        'lifeflow_premium_monthly', // subscription ID only
      ]);
    } catch (e) {
      debugPrint('⚠️ getProducts failed: $e');
      return [];
    }
  }

  // ── Purchase ───────────────────────────────────────────────────────────────

  /// Returns updated [CustomerInfo] on success, null on failure/cancellation.
  Future<CustomerInfo?> purchase(StoreProduct product) async {
    if (_purchaseInProgress) {
      return null;
    }
    _purchaseInProgress = true;
    try {
      await ensureCanPurchase();
      final result = await Purchases.purchase(
        PurchaseParams.storeProduct(product),
      );
      return result.customerInfo;
    } on ActivePremiumPurchaseException {
      rethrow;
    } on PurchasesError catch (e) {
      if (e.code != PurchasesErrorCode.purchaseCancelledError) {
        debugPrint('⚠️ Purchase error: ${e.message}');
      }
      return null;
    } catch (e) {
      debugPrint('⚠️ Purchase error: $e');
      return null;
    } finally {
      _purchaseInProgress = false;
    }
  }

  // ── Restore ────────────────────────────────────────────────────────────────

  /// Returns the exact restore result. SDK errors propagate to the paywall.
  Future<CustomerInfo> restorePurchases() async {
    await _ensureInitialized();
    return Purchases.restorePurchases();
  }
}
