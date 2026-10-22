import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:purchases_flutter/purchases_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:lifeflow/core/config/premium_config.dart';
import 'package:lifeflow/providers/premium_status_provider.dart';
import 'package:lifeflow/services/purchase_service.dart';

Map<String, dynamic> customer({required bool active}) {
  final now = DateTime.now().toUtc();
  final purchaseDate = now.subtract(const Duration(days: 2)).toIso8601String();
  final expiry = now.add(Duration(days: active ? 1 : -1)).toIso8601String();
  final entitlement = <String, dynamic>{
    'identifier': PremiumConfig.premiumEntitlementId,
    'isActive': active,
    'willRenew': active,
    'latestPurchaseDate': purchaseDate,
    'originalPurchaseDate': purchaseDate,
    'productIdentifier': 'lifeflow_premium_monthly',
    'productPlanIdentifier': '03',
    'isSandbox': true,
    'ownershipType': 'PURCHASED',
    'store': 'PLAY_STORE',
    'periodType': 'NORMAL',
    'expirationDate': expiry,
    'unsubscribeDetectedAt': null,
    'billingIssueDetectedAt': null,
  };
  final entitlements = {PremiumConfig.premiumEntitlementId: entitlement};
  return {
    'entitlements': {
      'all': entitlements,
      'active': active ? entitlements : <String, dynamic>{},
      'verification': 'NOT_REQUESTED',
    },
    'allPurchaseDates': {'lifeflow_premium_monthly': purchaseDate},
    'activeSubscriptions': active ? ['lifeflow_premium_monthly'] : <String>[],
    'allPurchasedProductIdentifiers': ['lifeflow_premium_monthly'],
    'nonSubscriptionTransactions': <dynamic>[],
    'firstSeen': purchaseDate,
    'originalAppUserId': 'billing-regression-test',
    'allExpirationDates': {'lifeflow_premium_monthly': expiry},
    'requestDate': now.toIso8601String(),
    'latestExpirationDate': expiry,
    'originalApplicationVersion': null,
    'originalPurchaseDate': null,
    'managementURL': null,
    'subscriptionsByProductIdentifier': <String, dynamic>{},
  };
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('purchases_flutter');
  late Map<String, dynamic> response;
  bool failRestore = false;
  bool failStatus = false;
  int statusReads = 0;
  Completer<Map<String, dynamic>>? delayedStatus;

  setUp(() {
    response = customer(active: true);
    failRestore = false;
    failStatus = false;
    statusReads = 0;
    delayedStatus = null;
    SharedPreferences.setMockInitialValues({
      PremiumConfig.trialStartKey: DateTime.now()
          .subtract(const Duration(days: 365))
          .toIso8601String(),
    });
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
      switch (call.method) {
        case 'getCustomerInfo':
          statusReads++;
          if (failStatus) {
            throw PlatformException(code: '10', message: 'Network unavailable');
          }
          if (delayedStatus != null) return delayedStatus!.future;
          return response;
        case 'restorePurchases':
          if (failRestore) {
            throw PlatformException(code: '10', message: 'Network unavailable');
          }
          return response;
        default:
          return null;
      }
    });
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null);
  });

  test('restore returns active customer information without a status refetch', () async {
    final service = PurchaseService.instance;
    final info = await service.restorePurchases();
    expect(service.hasPremium(info), isTrue);
    expect(statusReads, 0);
  });

  test('expired restore returns an inactive result instead of an SDK error', () async {
    response = customer(active: false);
    final info = await PurchaseService.instance.restorePurchases();
    expect(PurchaseService.instance.hasPremium(info), isFalse);
  });

  test('restore SDK failures propagate instead of becoming no-purchase results', () async {
    failRestore = true;
    await expectLater(
      PurchaseService.instance.restorePurchases(),
      throwsA(isA<PlatformException>()),
    );
  });

  test('provider applies the supplied restore result without another SDK read', () async {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    await container.read(premiumStatusProvider.future);
    final readsBefore = statusReads;
    await container.read(premiumStatusProvider.notifier).refresh(
          customerInfo: CustomerInfo.fromJson(customer(active: false)),
        );
    expect(statusReads, readsBefore);
    expect(container.read(premiumStatusProvider).requireValue.isPremium, isFalse);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getBool(cachedHasFullAccessKey), isFalse);
  });

  test('a failed status refresh preserves the last successful paid status', () async {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    await container.read(premiumStatusProvider.future);
    failStatus = true;
    await container.read(premiumStatusProvider.notifier).refresh();
    expect(container.read(premiumStatusProvider).requireValue.isPremium, isTrue);
  });

  test('an older request cannot overwrite a newer inactive restore result', () async {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    await container.read(premiumStatusProvider.future);
    delayedStatus = Completer<Map<String, dynamic>>();
    final oldRefresh = container.read(premiumStatusProvider.notifier).refresh();
    // Let the older call reach the mocked SDK before applying the restore.
    await Future<void>.delayed(Duration.zero);
    await container.read(premiumStatusProvider.notifier).refresh(
          customerInfo: CustomerInfo.fromJson(customer(active: false)),
        );
    delayedStatus!.complete(customer(active: true));
    await oldRefresh;
    expect(container.read(premiumStatusProvider).requireValue.isPremium, isFalse);
  });
}
