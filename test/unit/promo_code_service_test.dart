import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:lifeflow/core/config/premium_config.dart';
import 'package:lifeflow/services/promo_code_service.dart';

/// A code saved with no expiry, the way lifetime codes were stored before 1.2.0.
Future<void> _grandfather(String code) async {
  final prefs = await SharedPreferences.getInstance();
  await prefs.setString('promo_active_code', code);
  await prefs.remove('promo_expiry_date');
}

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

    test('lifetime codes can no longer be entered (FOUNDER, EARLYBIRD, AMBASSADOR)', () async {
      for (final code in ['FOUNDER', 'EARLYBIRD', 'AMBASSADOR']) {
        expect(await PromoCodeService.instance.activate(code),
            PromoActivationResult.invalid, reason: code);
      }
    });

    test('every new activation is timed and at most 90 days', () async {
      for (final code in PremiumConfig.promoCodes.keys) {
        SharedPreferences.setMockInitialValues({});
        await PromoCodeService.instance.activate(code);
        final expiry = await PromoCodeService.instance.expiryDate;
        expect(expiry, isNotNull, reason: code);
        expect(expiry!.difference(DateTime.now()).inDays <= 90, isTrue,
            reason: code);
      }
    });

    test('activation is case-insensitive — lowercase accepted', () async {
      final result = await PromoCodeService.instance.activate('welcome30');
      expect(result, PromoActivationResult.success);
    });

    test('activation is case-insensitive — mixed case accepted', () async {
      final result = await PromoCodeService.instance.activate('Welcome30');
      expect(result, PromoActivationResult.success);
    });
  });

  group('PromoCodeService one use per phone', () {
    test('a code cannot be activated again after it expires', () async {
      await PromoCodeService.instance.activate('WELCOME30');
      final prefs = await SharedPreferences.getInstance();
      final past = DateTime.now().subtract(const Duration(days: 1));
      await prefs.setString('promo_expiry_date', past.toIso8601String());
      expect(await PromoCodeService.instance.isActive, isFalse);
      expect(await PromoCodeService.instance.activate('welcome30'),
          PromoActivationResult.alreadyUsed);
      expect(await PromoCodeService.instance.isActive, isFalse);
    });

    test('a different code still works after one expires', () async {
      await PromoCodeService.instance.activate('WELCOME30');
      final prefs = await SharedPreferences.getInstance();
      final past = DateTime.now().subtract(const Duration(days: 1));
      await prefs.setString('promo_expiry_date', past.toIso8601String());
      await PromoCodeService.instance.isActive;
      expect(await PromoCodeService.instance.activate('COMEBACK30'),
          PromoActivationResult.success);
    });

    test('a code active from before 1.2.0 is added to the used list', () async {
      final prefs = await SharedPreferences.getInstance();
      final later = DateTime.now().add(const Duration(days: 5));
      await prefs.setString('promo_active_code', 'WELCOME60');
      await prefs.setString('promo_expiry_date', later.toIso8601String());
      expect(await PromoCodeService.instance.isActive, isTrue);
      expect(prefs.getStringList('promo_used_codes'), contains('WELCOME60'));
    });
  });

  group('PromoCodeService.isActive', () {
    test('false when nothing has been activated', () async {
      expect(await PromoCodeService.instance.isActive, isFalse);
    });

    test('lifetime code activated before 1.2.0 keeps working', () async {
      await _grandfather('FOUNDER');
      expect(await PromoCodeService.instance.isActive, isTrue);
    });

    test('no-expiry entry for any other code is revoked', () async {
      await _grandfather('WELCOME30');
      expect(await PromoCodeService.instance.isActive, isFalse);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString('promo_active_code'), isNull);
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
      await _grandfather('FOUNDER');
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
      await PromoCodeService.instance.activate('WELCOME60');
      expect(await PromoCodeService.instance.activeCode, 'WELCOME60');
    });

    test('returns uppercased code even when activated with lowercase', () async {
      await PromoCodeService.instance.activate('welcome30');
      expect(await PromoCodeService.instance.activeCode, 'WELCOME30');
    });
  });

  group('PromoCodeService.expiryDate', () {
    test('returns null for lifetime code', () async {
      await _grandfather('FOUNDER');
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
