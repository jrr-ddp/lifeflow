import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:purchases_flutter/purchases_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../core/config/premium_config.dart';
import '../core/platform/platform_info.dart';

/// Prevents opening checkout when this customer already owns active access.
class ActivePremiumPurchaseException implements Exception {
  final CustomerInfo customerInfo;
  const ActivePremiumPurchaseException(this.customerInfo);

  @override
  String toString() =>
      'Premium is already active. Manage your existing subscription.';
}

/// Safe customer-facing error; technical details stay in diagnostic logs.
class CheckoutException implements Exception {
  final String message;
  const CheckoutException(this.message);

  @override
  String toString() => message;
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
    if (_initialized) {
      return;
    }
    final pending = _initializing;
    if (pending != null) {
      return pending;
    }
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
      // Record trial start date on very first launch. Done before the store
      // setup so the free trial starts even when the store is unavailable.
      final prefs = await SharedPreferences.getInstance();
      if (!prefs.containsKey(PremiumConfig.trialStartKey)) {
        await prefs.setString(
          PremiumConfig.trialStartKey,
          DateTime.now().toIso8601String(),
        );
        debugPrint('✅ Premium trial started');
      }

      final apiKey = defaultTargetPlatform == TargetPlatform.android
          ? PremiumConfig.revenueCatAndroidKey
          : PremiumConfig.revenueCatIosKey;
      if (apiKey.isEmpty) {
        // No key for this platform yet: leave purchases unavailable rather
        // than configuring the store SDK with an empty key.
        debugPrint('⚠️ PurchaseService: no RevenueCat key for this platform');
        return;
      }

      await Purchases.setLogLevel(kDebugMode ? LogLevel.debug : LogLevel.error);
      await Purchases.configure(PurchasesConfiguration(apiKey));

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

  /// Sends purchases made outside the app (a Google Play promo code redeemed
  /// in the Play Store) to RevenueCat, then returns the fresh status.
  Future<CustomerInfo> syncStorePurchases() async {
    await _ensureInitialized();
    await Purchases.syncPurchasesForResult();
    return getCustomerInfo(forceRefresh: true);
  }

  /// Check again at checkout, even if the paywall displayed an older status.
  Future<void> ensureCanPurchase() async {
    await _ensureInitialized();
    // Re-link current store purchases after a reinstall/new anonymous ID.
    // This is a user-initiated checkout check, not automatic restore prompts.
    await Purchases.syncPurchasesForResult();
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
    return Purchases.getCustomerInfo().timeout(const Duration(seconds: 25));
  }

  Future<bool> get isPremium async {
    return hasPremium(await getCustomerInfo());
  }

  Future<bool> get isInTrial async {
    if (await isPremium) {
      return false;
    }
    final prefs = await SharedPreferences.getInstance();
    final startStr = prefs.getString(PremiumConfig.trialStartKey);
    if (startStr == null) {
      return false;
    }
    final elapsed = DateTime.now().difference(DateTime.parse(startStr)).inDays;
    return elapsed < PremiumConfig.trialDays;
  }

  Future<int> get trialDaysLeft async {
    final prefs = await SharedPreferences.getInstance();
    final startStr = prefs.getString(PremiumConfig.trialStartKey);
    if (startStr == null) {
      return 0;
    }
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
      final offerings = await Purchases.getOfferings().timeout(
        const Duration(seconds: 25),
      );
      final current = offerings.current;
      if (current == null || current.availablePackages.isEmpty) {
        throw const CheckoutException(
          'Plans are unavailable right now. Please try again later.',
        );
      }
      // Keep the base plan selected in RevenueCat. A bare subscription-ID
      // fallback can resolve to a different, inactive legacy base plan.
      return current.availablePackages.map((p) => p.storeProduct).toList();
    } catch (error) {
      debugPrint('Billing product lookup failed: $error');
      throw CheckoutException(messageForError(error));
    }
  }

  /// RevenueCat's Flutter methods throw PlatformException, not PurchasesError.
  /// Preserve the code in logs, but never expose raw store diagnostics in UI.
  static String messageForError(Object error) {
    if (error is CheckoutException) {
      return error.message;
    }
    if (error is TimeoutException) {
      return 'The store is taking too long to respond. Check your connection '
          'and try again.';
    }
    PurchasesErrorCode? code;
    if (error is PlatformException) {
      try {
        code = PurchasesErrorHelper.getErrorCode(error);
      } catch (_) {
        // Non-RevenueCat platform exceptions can have non-numeric codes.
      }
    } else if (error is PurchasesError) {
      code = error.code;
    }
    switch (code) {
      case PurchasesErrorCode.networkError:
      case PurchasesErrorCode.offlineConnectionError:
        return 'Could not connect to the store. Check your internet connection '
            'and try again.';
      case PurchasesErrorCode.productNotAvailableForPurchaseError:
        return 'This plan is unavailable for your '
            '${PlatformInfo.isIOS ? 'Apple ID' : 'Google Play account'} right '
            'now. Refresh plans and try again later.';
      case PurchasesErrorCode.paymentPendingError:
        return 'Your payment is pending. Complete it in '
            '${PlatformInfo.storeName}, then refresh purchase status. Do not '
            'start another purchase.';
      case PurchasesErrorCode.productAlreadyPurchasedError:
        return 'This purchase is already owned. Use Restore previous purchase '
            'to refresh your access.';
      default:
        return 'Could not complete the store request. Please try again. '
            'If payment was taken, use Restore previous purchase.';
    }
  }

  // ── Purchase ───────────────────────────────────────────────────────────────

  /// Returns CustomerInfo on success, null on cancellation or duplicate tap.
  /// Other failures propagate as CheckoutException so the UI can explain them.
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
    } on PlatformException catch (error) {
      debugPrint(
        'Billing checkout failed: code=${error.code}; '
        'message=${error.message}',
      );
      if (error.code == '1') {
        // RevenueCat purchaseCancelledError. Never show an error for cancel.
        return null;
      }
      throw CheckoutException(messageForError(error));
    } on PurchasesError catch (error) {
      if (error.code == PurchasesErrorCode.purchaseCancelledError) {
        return null;
      }
      debugPrint('Billing checkout failed: ${error.code}; ${error.message}');
      throw CheckoutException(messageForError(error));
    } catch (error) {
      debugPrint('Billing checkout failed before completion: $error');
      throw CheckoutException(messageForError(error));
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
