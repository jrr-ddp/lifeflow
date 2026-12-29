import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:purchases_flutter/purchases_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:lifeflow/services/purchase_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('purchases_flutter');
  final calls = <String>[];
  String? syncFailure;
  bool emptyOffering = false;
  final product = StoreProduct(
    'lifeflow_premium_yearly:03', 'Yearly access', 'Yearly',
    1500, 'INR 1,500', 'INR',
  );

  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async => null);
    await PurchaseService.instance.init();
  });

  setUp(() {
    calls.clear();
    syncFailure = null;
    emptyOffering = false;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
      calls.add(call.method);
      if (call.method == 'syncPurchasesForResult') {
        throw PlatformException(code: syncFailure ?? '10', message: 'Test error');
      }
      if (call.method == 'getOfferings') {
        if (emptyOffering) {
          return {'current': null, 'all': <String, dynamic>{}};
        }
        throw PlatformException(code: '10', message: 'Network unavailable');
      }
      return null;
    });
  });

  tearDownAll(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null);
  });

  test('network catalog failure remains an actionable error', () async {
    await expectLater(PurchaseService.instance.getProducts(), throwsA(
      isA<CheckoutException>().having((e) => e.message, 'message', contains('connection')),
    ));
    expect(calls, isNot(contains('getProductInfo')));
  });

  test('empty offering never falls back to a legacy subscription ID', () async {
    emptyOffering = true;
    await expectLater(PurchaseService.instance.getProducts(), throwsA(isA<CheckoutException>()));
    expect(calls, ['getOfferings']);
  });

  test('failed ownership check blocks checkout and releases purchase lock', () async {
    for (var attempt = 0; attempt < 2; attempt++) {
      await expectLater(PurchaseService.instance.purchase(product),
          throwsA(isA<CheckoutException>()));
    }
    expect(calls.where((m) => m == 'syncPurchasesForResult'), hasLength(2));
    expect(calls.any((m) => m.startsWith('purchase')), isFalse);
  });

  test('store cancellation is not surfaced as a checkout error', () async {
    syncFailure = '1';
    expect(await PurchaseService.instance.purchase(product), isNull);
    expect(calls.any((m) => m.startsWith('purchase')), isFalse);
  });

  test('non-numeric platform error code is handled without parser failure', () {
    expect(PurchaseService.messageForError(PlatformException(code: 'unavailable')),
        contains('try again'));
  });
}
