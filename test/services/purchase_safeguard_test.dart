import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:purchases_flutter/purchases_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:lifeflow/core/config/premium_config.dart';
import 'package:lifeflow/services/purchase_service.dart';

// Reuse the CustomerInfo fixture supplied with the earlier billing fix.
import 'billing_status_regression_test.dart' show customer;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('purchases_flutter');
  final product = StoreProduct(
    PremiumConfig.yearlyProductId,
    'Premium yearly',
    'Premium yearly',
    49.99,
    'AED 49.99',
    'AED',
  );
  late Map<String, dynamic> response;
  late List<String> calls;
  bool failStatus = false;
  Completer<Map<String, dynamic>>? pendingStatus;

  setUp(() {
    response = customer(active: true);
    calls = [];
    failStatus = false;
    pendingStatus = null;
    SharedPreferences.setMockInitialValues({
      PremiumConfig.trialStartKey: DateTime.now().toIso8601String(),
    });
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
          calls.add(call.method);
          if (call.method == 'getCustomerInfo') {
            if (failStatus) {
              throw PlatformException(
                code: '10',
                message: 'Network unavailable',
              );
            }
            return pendingStatus == null
                ? response
                : await pendingStatus!.future;
          }
          if (call.method.startsWith('purchase')) {
            // Stop at checkout; no real store purchase takes place in this test.
            throw PlatformException(code: '1', message: 'Purchase cancelled');
          }
          if (call.method == 'syncPurchasesForResult') {
            // RevenueCat answers a sync with the customer's current status.
            return response;
          }
          return null;
        });
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null);
  });

  bool checkoutOpened() => calls.any((method) => method.startsWith('purchase'));

  test(
    'active subscription blocks another checkout at the service boundary',
    () async {
      await expectLater(
        PurchaseService.instance.purchase(product),
        throwsA(isA<ActivePremiumPurchaseException>()),
      );
      expect(checkoutOpened(), isFalse);
      expect(calls, contains('invalidateCustomerInfoCache'));
    },
  );

  test('active lifetime entitlement blocks another checkout', () async {
    response['activeSubscriptions'] = <String>[];
    final entry =
        response['entitlements']['active'][PremiumConfig.premiumEntitlementId];
    entry['productIdentifier'] = PremiumConfig.lifetimeProductId;
    entry['expirationDate'] = null;
    response['latestExpirationDate'] = null;
    await expectLater(
      PurchaseService.instance.purchase(product),
      throwsA(isA<ActivePremiumPurchaseException>()),
    );
    expect(checkoutOpened(), isFalse);
  });

  test(
    'active subscription still blocks checkout if entitlement mapping is missing',
    () async {
      response['entitlements']['active'] = <String, dynamic>{};
      await expectLater(
        PurchaseService.instance.purchase(product),
        throwsA(isA<ActivePremiumPurchaseException>()),
      );
      expect(checkoutOpened(), isFalse);
    },
  );

  test(
    'expired purchases and a local free trial permit reaching checkout',
    () async {
      response = customer(active: false);
      await PurchaseService.instance.purchase(product);
      expect(checkoutOpened(), isTrue);
      final fetch = calls.indexOf('getCustomerInfo');
      final checkout = calls.indexWhere(
        (method) => method.startsWith('purchase'),
      );
      expect(fetch, lessThan(checkout));
    },
  );

  test('failed ownership check never opens checkout', () async {
    failStatus = true;

    await expectLater(
      PurchaseService.instance.purchase(product),
      throwsA(isA<CheckoutException>()),
    );

    expect(checkoutOpened(), isFalse);
  });

  test('simultaneous purchase calls open at most one checkout', () async {
    pendingStatus = Completer<Map<String, dynamic>>();
    final first = PurchaseService.instance.purchase(product);
    await Future<void>.delayed(Duration.zero);
    expect(await PurchaseService.instance.purchase(product), isNull);
    pendingStatus!.complete(customer(active: false));
    await first;
    expect(calls.where((method) => method.startsWith('purchase')).length, 1);
  });
}
