import 'package:flutter_test/flutter_test.dart';
import 'package:lifeflow/core/config/premium_config.dart';
import 'package:lifeflow/providers/premium_status_provider.dart';

void main() {
  group('PremiumConfig free tier limits', () {
    // Transactions, bills and tasks are intentionally uncapped (Sept 2026
    // relaunch) — the daily logging loop stays free forever. Only
    // accounts/assets/recurring templates remain count-gated.
    test('freeAccountLimit is 2', () {
      expect(PremiumConfig.freeAccountLimit, 2);
    });

    test('freeAssetLimit is 3', () {
      expect(PremiumConfig.freeAssetLimit, 3);
    });

    test('freeRecurringLimit is 5', () {
      expect(PremiumConfig.freeRecurringLimit, 5);
    });

    test('trialDays is 30 ("Founding Access")', () {
      expect(PremiumConfig.trialDays, 30);
    });

    test('premiumEntitlementId is "premium"', () {
      expect(PremiumConfig.premiumEntitlementId, 'premium');
    });
  });

  group('PremiumConfig promo codes', () {
    test('promoCodes is not empty', () {
      expect(PremiumConfig.promoCodes, isNotEmpty);
    });

    test('no retired code can be entered again', () {
      for (final code in PremiumConfig.retiredCodes) {
        expect(PremiumConfig.promoCodes.containsKey(code), isFalse,
            reason: code);
      }
    });

    test('old lifetime codes are retired, not deleted', () {
      for (final code in ['FOUNDER', 'EARLYBIRD', 'AMBASSADOR']) {
        expect(PremiumConfig.retiredCodes, contains(code));
      }
    });

    test('every code gives 1 to 90 days', () {
      for (final e in PremiumConfig.promoCodes.entries) {
        expect(e.value.days > 0 && e.value.days <= PremiumConfig.maxPromoDays,
            isTrue, reason: e.key);
      }
    });

    test('every date window is a real range (start before end)', () {
      for (final e in PremiumConfig.promoCodes.entries) {
        final start = e.value.startDate;
        final end = e.value.endDate;
        if (start != null && end != null) {
          expect(start.isBefore(end), isTrue, reason: e.key);
        }
        // yyyymmdd must survive the round trip (no 20261332 typos)
        if (e.value.from != null) {
          expect(start!.month, e.value.from! ~/ 100 % 100, reason: e.key);
          expect(start.day, e.value.from! % 100, reason: e.key);
        }
        if (e.value.until != null) {
          expect(end!.month, e.value.until! ~/ 100 % 100, reason: e.key);
          expect(end.day, e.value.until! % 100, reason: e.key);
        }
      }
    });

    test('campaign codes and windows', () {
      final xmas = PremiumConfig.promoCodes['XMAS2026']!;
      expect(xmas.days, 30);
      expect(xmas.notStartedOn(DateTime(2026, 12, 14, 23, 59)), isTrue);
      expect(xmas.notStartedOn(DateTime(2026, 12, 15)), isFalse);
      expect(xmas.endedOn(DateTime(2027, 1, 5, 23, 59)), isFalse);
      expect(xmas.endedOn(DateTime(2027, 1, 6)), isTrue);
      expect(PremiumConfig.promoCodes['NEWYEAR2027']!.days, 30);
      expect(PremiumConfig.promoCodes['WELCOME30']!.days, 30);
      expect(PremiumConfig.promoCodes['WELCOME30']!.from, isNull);
    });

    test('unknown code is not in map', () {
      expect(PremiumConfig.promoCodes.containsKey('NOTACODE'), isFalse);
    });

    test('codes are stored in UPPERCASE keys', () {
      for (final key in [
        ...PremiumConfig.promoCodes.keys,
        ...PremiumConfig.retiredCodes,
      ]) {
        expect(key, equals(key.toUpperCase()),
            reason: 'Promo key "$key" must be UPPERCASE');
      }
    });
  });

  group('PremiumConfig product IDs', () {
    test('lifetimeProductId matches expected value', () {
      expect(PremiumConfig.lifetimeProductId, 'lifeflow_premium_lifetime');
    });

    test('yearlyProductId matches expected value', () {
      expect(PremiumConfig.yearlyProductId, 'lifeflow_premium_yearly:03');
    });

    test('monthlyProductId matches expected value', () {
      expect(PremiumConfig.monthlyProductId, 'lifeflow_premium_monthly:03');
    });

    test('all product IDs start with lifeflow_premium_', () {
      expect(PremiumConfig.lifetimeProductId, startsWith('lifeflow_premium_'));
      expect(PremiumConfig.yearlyProductId, startsWith('lifeflow_premium_'));
      expect(PremiumConfig.monthlyProductId, startsWith('lifeflow_premium_'));
    });
  });

  group('PremiumStatus.hasFullAccess', () {
    test('true when isPremium', () {
      const status = PremiumStatus(
          isPremium: true, isInTrial: false, isPromoActive: false, trialDaysLeft: 0);
      expect(status.hasFullAccess, isTrue);
    });

    test('true when isInTrial', () {
      const status = PremiumStatus(
          isPremium: false, isInTrial: true, isPromoActive: false, trialDaysLeft: 3);
      expect(status.hasFullAccess, isTrue);
    });

    test('true when isPromoActive', () {
      const status = PremiumStatus(
          isPremium: false, isInTrial: false, isPromoActive: true, trialDaysLeft: 0);
      expect(status.hasFullAccess, isTrue);
    });

    test('false when all flags are false (free user)', () {
      const status = PremiumStatus.free();
      expect(status.hasFullAccess, isFalse);
    });

    test('true when isPremium and isInTrial are both true', () {
      const status = PremiumStatus(
          isPremium: true, isInTrial: true, isPromoActive: false, trialDaysLeft: 2);
      expect(status.hasFullAccess, isTrue);
    });
  });

  group('PremiumStatus.statusLabel', () {
    test('"Premium" when isPremium', () {
      const status = PremiumStatus(
          isPremium: true, isInTrial: false, isPromoActive: false, trialDaysLeft: 0);
      expect(status.statusLabel, 'Premium');
    });

    test('"Trial (5 days left)" when 5 trial days remain', () {
      const status = PremiumStatus(
          isPremium: false, isInTrial: true, isPromoActive: false, trialDaysLeft: 5);
      expect(status.statusLabel, 'Trial (5 days left)');
    });

    test('"Trial (1 day left)" uses singular form', () {
      const status = PremiumStatus(
          isPremium: false, isInTrial: true, isPromoActive: false, trialDaysLeft: 1);
      expect(status.statusLabel, 'Trial (1 day left)');
    });

    test('"Promo Active" when promo is active', () {
      const status = PremiumStatus(
          isPremium: false, isInTrial: false, isPromoActive: true, trialDaysLeft: 0);
      expect(status.statusLabel, 'Promo Active');
    });

    test('"Free" when no access', () {
      const status = PremiumStatus.free();
      expect(status.statusLabel, 'Free');
    });

    test('isPremium takes priority over trial in label', () {
      const status = PremiumStatus(
          isPremium: true, isInTrial: true, isPromoActive: false, trialDaysLeft: 3);
      expect(status.statusLabel, 'Premium');
    });
  });

  group('PremiumStatus.free() constructor', () {
    test('isPremium is false', () {
      expect(const PremiumStatus.free().isPremium, isFalse);
    });

    test('isInTrial is false', () {
      expect(const PremiumStatus.free().isInTrial, isFalse);
    });

    test('isPromoActive is false', () {
      expect(const PremiumStatus.free().isPromoActive, isFalse);
    });

    test('trialDaysLeft is 0', () {
      expect(const PremiumStatus.free().trialDaysLeft, 0);
    });
  });
}
