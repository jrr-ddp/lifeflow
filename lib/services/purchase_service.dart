import 'package:flutter/foundation.dart';
import 'package:purchases_flutter/purchases_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../core/config/premium_config.dart';

/// Wraps RevenueCat SDK. Call [init] once in bootstrap.
/// All other code should read Premium status via [premiumStatusProvider].
class PurchaseService {
  PurchaseService._();
  static final PurchaseService instance = PurchaseService._();

  bool _initialized = false;

  // ── Init ───────────────────────────────────────────────────────────────────

  Future<void> init() async {
    if (_initialized) return;
    try {
      await Purchases.setLogLevel(
        kDebugMode ? LogLevel.debug : LogLevel.error,
      );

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

  Future<bool> get isPremium async {
    if (!_initialized) return false;
    try {
      final info = await Purchases.getCustomerInfo();
      return info.entitlements.active.containsKey(PremiumConfig.premiumEntitlementId);
    } catch (e) {
      debugPrint('⚠️ isPremium check failed: $e');
      return false;
    }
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
    return (PremiumConfig.trialDays - elapsed).clamp(0, PremiumConfig.trialDays);
  }

  // ── Products ───────────────────────────────────────────────────────────────

  Future<List<StoreProduct>> getProducts() async {
    if (!_initialized) return [];
    try {
      // Try Offerings first (RevenueCat recommended — handles base plan IDs automatically)
      final offerings = await Purchases.getOfferings();
      final current = offerings.current;
      if (current != null && current.availablePackages.isNotEmpty) {
        debugPrint('✅ Loaded ${current.availablePackages.length} packages from offering');
        return current.availablePackages.map((p) => p.storeProduct).toList();
      }
      debugPrint('⚠️ No packages in current offering, falling back to getProducts()');
      // Fallback: fetch by subscription ID (without base plan suffix)
      return await Purchases.getProducts([
        PremiumConfig.lifetimeProductId,                // one-time purchase
        'lifeflow_premium_yearly',                      // subscription ID only
        'lifeflow_premium_monthly',                     // subscription ID only
      ]);
    } catch (e) {
      debugPrint('⚠️ getProducts failed: $e');
      return [];
    }
  }

  // ── Purchase ───────────────────────────────────────────────────────────────

  /// Returns updated [CustomerInfo] on success, null on failure/cancellation.
  Future<CustomerInfo?> purchase(StoreProduct product) async {
    if (!_initialized) return null;
    try {
      final result = await Purchases.purchase(
        PurchaseParams.storeProduct(product),
      );
      return result.customerInfo;
    } on PurchasesError catch (e) {
      if (e.code != PurchasesErrorCode.purchaseCancelledError) {
        debugPrint('⚠️ Purchase error: ${e.message}');
      }
      return null;
    } catch (e) {
      debugPrint('⚠️ Purchase error: $e');
      return null;
    }
  }

  // ── Restore ────────────────────────────────────────────────────────────────

  /// Restores previous purchases. Returns true if Premium was restored.
  Future<bool> restorePurchases() async {
    if (!_initialized) return false;
    try {
      final info = await Purchases.restorePurchases();
      return info.entitlements.active.containsKey(PremiumConfig.premiumEntitlementId);
    } catch (e) {
      debugPrint('⚠️ Restore failed: $e');
      return false;
    }
  }
}
