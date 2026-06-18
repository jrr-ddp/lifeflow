import 'package:flutter_test/flutter_test.dart';
import 'package:lifeflow/core/config/premium_config.dart';
import 'package:lifeflow/providers/premium_status_provider.dart';

void main() {
  group('PremiumConfig free tier limits', () {
    test('freeTransactionLimit is 50', () {
      expect(PremiumConfig.freeTransactionLimit, 50);
    });

    test('freeBillLimit is 5', () {
      expect(PremiumConfig.freeBillLimit, 5);
    });

    test('freeTaskLimit is 20', () {
      expect(PremiumConfig.freeTaskLimit, 20);
    });

    test('freeAccountLimit is 1', () {
      expect(PremiumConfig.freeAccountLimit, 1);
    });

    test('freeAssetLimit is 2', () {
      expect(PremiumConfig.freeAssetLimit, 2);
    });

    test('freeRecurringLimit is 3', () {
      expect(PremiumConfig.freeRecurringLimit, 3);
    });

    test('freeAllowTransfers is false', () {
      expect(PremiumConfig.freeAllowTransfers, isFalse);
    });

    test('freeAllowCustomCategories is false', () {
      expect(PremiumConfig.freeAllowCustomCategories, isFalse);
    });

    test('trialDays is 7', () {
      expect(PremiumConfig.trialDays, 7);
    });

    test('premiumEntitlementId is "premium"', () {
      expect(PremiumConfig.premiumEntitlementId, 'premium');
    });
  });

  group('PremiumConfig promo codes', () {
    test('promoCodes is not empty', () {
      expect(PremiumConfig.promoCodes, isNotEmpty);
    });

    test('FOUNDER code grants lifetime access (null days)', () {
      expect(PremiumConfig.promoCodes['FOUNDER'], isNull);
    });

    test('EARLYBIRD code grants lifetime access (null days)', () {
      expect(PremiumConfig.promoCodes['EARLYBIRD'], isNull);
    });

    test('AMBASSADOR code grants lifetime access (null days)', () {
      expect(PremiumConfig.promoCodes['AMBASSADOR'], isNull);
    });

    test('WELCOME30 code grants 30 days', () {
      expect(PremiumConfig.promoCodes['WELCOME30'], 30);
    });

    test('LIFEFLOWBETA code grants 90 days', () {
      expect(PremiumConfig.promoCodes['LIFEFLOWBETA'], 90);
    });

    test('BLACKFRIDAY code grants 60 days', () {
      expect(PremiumConfig.promoCodes['BLACKFRIDAY'], 60);
    });

    test('STUDENT code grants 180 days', () {
      expect(PremiumConfig.promoCodes['STUDENT'], 180);
    });

    test('unknown code is not in map', () {
      expect(PremiumConfig.promoCodes.containsKey('NOTACODE'), isFalse);
    });

    test('all timed codes have positive day count', () {
      for (final entry in PremiumConfig.promoCodes.entries) {
        if (entry.value != null) {
          expect(entry.value! > 0, isTrue,
              reason: '${entry.key} must have a positive day count');
        }
      }
    });

    test('codes are stored in UPPERCASE keys', () {
      for (final key in PremiumConfig.promoCodes.keys) {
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
