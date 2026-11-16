import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:lifeflow/core/config/premium_config.dart';
import 'package:lifeflow/services/promo_code_service.dart';

final _svc = PromoCodeService.instance;

/// A code saved with no expiry, the way lifetime codes were stored before 1.2.0.
Future<void> _grandfather(String code) async {
  final prefs = await SharedPreferences.getInstance();
  await prefs.setString('promo_active_code', code);
  await prefs.remove('promo_expiry_date');
}

/// A code activated earlier that is still running for [daysLeft] more days.
Future<void> _activeFromBefore(String code, int daysLeft) async {
  final prefs = await SharedPreferences.getInstance();
  await prefs.setString('promo_active_code', code);
  await prefs.setString(
    'promo_expiry_date',
    DateTime.now().add(Duration(days: daysLeft)).toIso8601String(),
  );
}

Future<void> _expireNow() async {
  final prefs = await SharedPreferences.getInstance();
  final past = DateTime.now().subtract(const Duration(days: 1));
  await prefs.setString('promo_expiry_date', past.toIso8601String());
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('PromoCodeService.activate', () {
    test('returns invalid for unknown, empty and blank input', () async {
      for (final raw in ['NOTAVALIDCODE', '', '   ']) {
        expect(
          await _svc.activate(raw),
          PromoActivationResult.invalid,
          reason: raw,
        );
      }
    });

    test('returns success for an always-on code (WELCOME30)', () async {
      expect(await _svc.activate('WELCOME30'), PromoActivationResult.success);
    });

    test('activation is case-insensitive', () async {
      expect(await _svc.activate('welcome30'), PromoActivationResult.success);
      SharedPreferences.setMockInitialValues({});
      expect(await _svc.activate('Comeback30'), PromoActivationResult.success);
    });

    test('spaces inside a typed code are ignored ("Xmas 2026")', () async {
      expect(
        await _svc.activate(' Xmas 2026 ', now: DateTime(2026, 12, 20)),
        PromoActivationResult.success,
      );
      expect(await _svc.activeCode, 'XMAS2026');
    });

    test('retired codes say "ended" (FOUNDER, STUDENT, old XMAS)', () async {
      for (final code in ['FOUNDER', 'founder', 'STUDENT', 'XMAS']) {
        expect(
          await _svc.activate(code),
          PromoActivationResult.ended,
          reason: code,
        );
      }
      expect(await _svc.isActive, isFalse);
    });

    test('every code gives its days inside its window, at most 90', () async {
      for (final e in PremiumConfig.promoCodes.entries) {
        SharedPreferences.setMockInitialValues({});
        final now = e.value.startDate ?? DateTime(2026, 11, 16);
        expect(
          await _svc.activate(e.key, now: now),
          PromoActivationResult.success,
          reason: e.key,
        );
        final prefs = await SharedPreferences.getInstance();
        final expiry = DateTime.parse(prefs.getString('promo_expiry_date')!);
        final days = expiry.difference(now).inDays;
        expect(days, e.value.days, reason: e.key);
        expect(days <= 90, isTrue, reason: e.key);
      }
    });
  });

  group('Seasonal date windows', () {
    test('XMAS2026 before 15 Dec: not started, nothing saved', () async {
      expect(
        await _svc.activate('XMAS2026', now: DateTime(2026, 12, 14, 22)),
        PromoActivationResult.notStarted,
      );
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString('promo_active_code'), isNull);
      expect(prefs.getStringList('promo_used_codes'), isNull);
    });

    test('XMAS2026 works on the first and last day', () async {
      expect(
        await _svc.activate('XMAS2026', now: DateTime(2026, 12, 15, 0, 1)),
        PromoActivationResult.success,
      );
      SharedPreferences.setMockInitialValues({});
      expect(
        await _svc.activate('XMAS2026', now: DateTime(2027, 1, 5, 23, 59)),
        PromoActivationResult.success,
      );
    });

    test('XMAS2026 after 5 Jan: ended', () async {
      expect(
        await _svc.activate('XMAS2026', now: DateTime(2027, 1, 6)),
        PromoActivationResult.ended,
      );
    });

    test('a not-started code can still be used once it starts', () async {
      await _svc.activate('NEWYEAR2027', now: DateTime(2026, 12, 1));
      expect(
        await _svc.activate('NEWYEAR2027', now: DateTime(2026, 12, 26)),
        PromoActivationResult.success,
      );
    });
  });

  group('One use per phone', () {
    test('a code cannot be activated again after it expires', () async {
      await _svc.activate('WELCOME30');
      await _expireNow();
      expect(await _svc.isActive, isFalse);
      expect(
        await _svc.activate('welcome30'),
        PromoActivationResult.alreadyUsed,
      );
      expect(await _svc.isActive, isFalse);
    });

    test('a different code still works after one expires', () async {
      await _svc.activate('WELCOME30');
      await _expireNow();
      await _svc.isActive;
      expect(await _svc.activate('COMEBACK30'), PromoActivationResult.success);
    });

    test('a code active from before 1.2.0 goes on the used list', () async {
      await _activeFromBefore('WELCOME30', 5);
      expect(await _svc.isActive, isTrue);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getStringList('promo_used_codes'), contains('WELCOME30'));
    });
  });

  group('Codes people already have (update must not take them away)', () {
    test('old lifetime code keeps working', () async {
      await _grandfather('FOUNDER');
      expect(await _svc.isActive, isTrue);
      expect(await _svc.daysLeft, 9999);
      expect(await _svc.expiryDate, isNull);
    });

    test('retired timed code keeps working until its end date', () async {
      await _activeFromBefore('BETAFAMILY', 200);
      expect(await _svc.isActive, isTrue);
      expect(await _svc.activeCode, 'BETAFAMILY');
    });

    test('retired timed code stops after its end date', () async {
      await _activeFromBefore('STUDENT', 3);
      await _expireNow();
      expect(await _svc.isActive, isFalse);
    });

    test('no-end-date entry for a non-lifetime code is revoked', () async {
      await _grandfather('WELCOME30');
      expect(await _svc.isActive, isFalse);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString('promo_active_code'), isNull);
    });

    test('a code that is neither current nor retired is revoked', () async {
      await _activeFromBefore('MADEUPCODE', 10);
      expect(await _svc.isActive, isFalse);
    });
  });

  group('Status', () {
    test('nothing active by default', () async {
      expect(await _svc.isActive, isFalse);
      expect(await _svc.activeCode, isNull);
    });

    test('daysLeft is about 30 for WELCOME30', () async {
      await _svc.activate('WELCOME30');
      final days = await _svc.daysLeft;
      expect(days, greaterThanOrEqualTo(30));
      expect(days, lessThanOrEqualTo(31));
    });

    test('activeCode is upper-cased; expiryDate is in the future', () async {
      await _svc.activate('welcome30');
      expect(await _svc.activeCode, 'WELCOME30');
      expect((await _svc.expiryDate)!.isAfter(DateTime.now()), isTrue);
    });
  });
}
