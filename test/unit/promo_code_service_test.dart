import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:lifeflow/services/promo_code_service.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('PromoCodeService.activate', () {
    test('returns invalid for completely unknown code', () async {
      final result = await PromoCodeService.instance.activate('NOTAVALIDCODE');
      expect(result, PromoActivationResult.invalid);
    });

    test('returns invalid for empty string', () async {
      final result = await PromoCodeService.instance.activate('');
      expect(result, PromoActivationResult.invalid);
    });

    test('returns invalid for whitespace-only input', () async {
      final result = await PromoCodeService.instance.activate('   ');
      expect(result, PromoActivationResult.invalid);
    });

    test('returns success for a valid timed code (WELCOME30)', () async {
      final result = await PromoCodeService.instance.activate('WELCOME30');
      expect(result, PromoActivationResult.success);
    });

    test('returns success for a valid lifetime code (FOUNDER)', () async {
      final result = await PromoCodeService.instance.activate('FOUNDER');
      expect(result, PromoActivationResult.success);
    });

    test('activation is case-insensitive — lowercase accepted', () async {
      final result = await PromoCodeService.instance.activate('welcome30');
      expect(result, PromoActivationResult.success);
    });

    test('activation is case-insensitive — mixed case accepted', () async {
      final result = await PromoCodeService.instance.activate('Founder');
      expect(result, PromoActivationResult.success);
    });
  });

  group('PromoCodeService.isActive', () {
    test('false when nothing has been activated', () async {
      expect(await PromoCodeService.instance.isActive, isFalse);
    });

    test('true after activating a lifetime code', () async {
      await PromoCodeService.instance.activate('FOUNDER');
      expect(await PromoCodeService.instance.isActive, isTrue);
    });

    test('true after activating a timed code that has not expired', () async {
      await PromoCodeService.instance.activate('WELCOME30');
      expect(await PromoCodeService.instance.isActive, isTrue);
    });

    test('false after an expired timed code (manually injected past date)', () async {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('promo_active_code', 'WELCOME30');
      final yesterday = DateTime.now().subtract(const Duration(days: 1));
      await prefs.setString('promo_expiry_date', yesterday.toIso8601String());

      expect(await PromoCodeService.instance.isActive, isFalse);
    });

    test('false after code is expired — prefs are cleaned up', () async {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('promo_active_code', 'WELCOME30');
      final yesterday = DateTime.now().subtract(const Duration(days: 1));
      await prefs.setString('promo_expiry_date', yesterday.toIso8601String());

      await PromoCodeService.instance.isActive; // triggers cleanup
      expect(prefs.getString('promo_active_code'), isNull);
    });
  });

  group('PromoCodeService.daysLeft', () {
    test('returns 9999 for a lifetime code', () async {
      await PromoCodeService.instance.activate('FOUNDER');
      expect(await PromoCodeService.instance.daysLeft, 9999);
    });

    test('returns approx 30 for WELCOME30 (activated now)', () async {
      await PromoCodeService.instance.activate('WELCOME30');
      final days = await PromoCodeService.instance.daysLeft;
      // daysLeft = inDays + 1, so fresh activation yields 30 or 31
      expect(days, greaterThanOrEqualTo(30));
      expect(days, lessThanOrEqualTo(31));
    });

    test('returns approx 90 for LIFEFLOWBETA (activated now)', () async {
      await PromoCodeService.instance.activate('LIFEFLOWBETA');
      final days = await PromoCodeService.instance.daysLeft;
      // daysLeft = inDays + 1, so fresh activation yields 90 or 91
      expect(days, greaterThanOrEqualTo(90));
      expect(days, lessThanOrEqualTo(91));
    });
  });

  group('PromoCodeService.activeCode', () {
    test('returns null when no code is active', () async {
      expect(await PromoCodeService.instance.activeCode, isNull);
    });

    test('returns the activated code', () async {
      await PromoCodeService.instance.activate('FOUNDER');
      expect(await PromoCodeService.instance.activeCode, 'FOUNDER');
    });

    test('returns uppercased code even when activated with lowercase', () async {
      await PromoCodeService.instance.activate('welcome30');
      expect(await PromoCodeService.instance.activeCode, 'WELCOME30');
    });
  });

  group('PromoCodeService.expiryDate', () {
    test('returns null for lifetime code', () async {
      await PromoCodeService.instance.activate('FOUNDER');
      expect(await PromoCodeService.instance.expiryDate, isNull);
    });

    test('returns a future date for timed code', () async {
      await PromoCodeService.instance.activate('WELCOME30');
      final expiry = await PromoCodeService.instance.expiryDate;
      expect(expiry, isNotNull);
      expect(expiry!.isAfter(DateTime.now()), isTrue);
    });
  });
}
