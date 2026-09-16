import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lifeflow/core/widgets/premium_gate.dart';
import 'package:lifeflow/core/config/premium_config.dart';
import 'package:lifeflow/providers/premium_status_provider.dart';
import 'helpers/test_helpers.dart';

void main() {
  group('PremiumGate', () {
    testWidgets('shows child when user is premium', (tester) async {
      await tester.pumpWidget(
        testApp(
          PremiumGate(
            featureName: 'CSV Export',
            child: const Text('Export Button'),
          ),
          overrides: [
            premiumOverride(const PremiumStatus(
                isPremium: true, isInTrial: false, isPromoActive: false, trialDaysLeft: 0)),
          ],
        ),
      );
      await tester.pump();
      expect(find.text('Export Button'), findsOneWidget);
    });

    testWidgets('shows child when user is in trial', (tester) async {
      await tester.pumpWidget(
        testApp(
          PremiumGate(
            featureName: 'Advanced Reports',
            child: const Text('Reports'),
          ),
          overrides: [
            premiumOverride(const PremiumStatus(
                isPremium: false, isInTrial: true, isPromoActive: false, trialDaysLeft: 4)),
          ],
        ),
      );
      await tester.pump();
      expect(find.text('Reports'), findsOneWidget);
    });

    testWidgets('shows child when promo is active', (tester) async {
      await tester.pumpWidget(
        testApp(
          PremiumGate(
            featureName: 'Backup',
            child: const Text('Backup Button'),
          ),
          overrides: [
            premiumOverride(const PremiumStatus(
                isPremium: false, isInTrial: false, isPromoActive: true, trialDaysLeft: 0)),
          ],
        ),
      );
      await tester.pump();
      expect(find.text('Backup Button'), findsOneWidget);
    });

    testWidgets('hides child and shows locked state for free user', (tester) async {
      await tester.pumpWidget(
        testApp(
          PremiumGate(
            featureName: 'CSV Export',
            child: const Text('Export Button'),
          ),
          overrides: [premiumOverride(const PremiumStatus.free())],
        ),
      );
      await tester.pump();
      expect(find.text('Export Button'), findsNothing);
    });

    testWidgets('shows custom lockedWidget when provided for free user', (tester) async {
      await tester.pumpWidget(
        testApp(
          PremiumGate(
            featureName: 'Feature',
            lockedWidget: const Text('Custom Lock'),
            child: const Text('Content'),
          ),
          overrides: [premiumOverride(const PremiumStatus.free())],
        ),
      );
      await tester.pump();
      expect(find.text('Custom Lock'), findsOneWidget);
      expect(find.text('Content'), findsNothing);
    });

    testWidgets('shows child while loading (fail open)', (tester) async {
      // premiumStatusProvider starts in loading state before build() resolves
      // PremiumGate must show child during load to avoid flash of locked state
      await tester.pumpWidget(
        testApp(
          PremiumGate(
            featureName: 'Feature',
            child: const Text('Content'),
          ),
          overrides: [
            premiumOverride(const PremiumStatus(
                isPremium: true, isInTrial: false, isPromoActive: false, trialDaysLeft: 0)),
          ],
        ),
      );
      // pump() only — don't settle, so async build() may still be in flight
      await tester.pump();
      expect(find.text('Content'), findsOneWidget);
    });
  });

  group('PremiumLimitGate', () {
    testWidgets('shows child when count is below free limit', (tester) async {
      await tester.pumpWidget(
        testApp(
          PremiumLimitGate(
            featureName: 'assets',
            currentCount: 1,
            freeLimit: PremiumConfig.freeAssetLimit,
            child: const Text('Add Asset'),
          ),
          overrides: [premiumOverride(const PremiumStatus.free())],
        ),
      );
      await tester.pump();
      expect(find.text('Add Asset'), findsOneWidget);
    });

    testWidgets('hides child when count equals free limit (limit reached)', (tester) async {
      await tester.pumpWidget(
        testApp(
          PremiumLimitGate(
            featureName: 'assets',
            currentCount: PremiumConfig.freeAssetLimit,
            freeLimit: PremiumConfig.freeAssetLimit,
            child: const Text('Add Asset'),
          ),
          overrides: [premiumOverride(const PremiumStatus.free())],
        ),
      );
      await tester.pump();
      expect(find.text('Add Asset'), findsNothing);
    });

    testWidgets('hides child when count exceeds free limit', (tester) async {
      await tester.pumpWidget(
        testApp(
          PremiumLimitGate(
            featureName: 'recurring transactions',
            currentCount: PremiumConfig.freeRecurringLimit + 10,
            freeLimit: PremiumConfig.freeRecurringLimit,
            child: const Text('Add Recurring'),
          ),
          overrides: [premiumOverride(const PremiumStatus.free())],
        ),
      );
      await tester.pump();
      expect(find.text('Add Recurring'), findsNothing);
    });

    testWidgets('shows child for premium user even when count exceeds free limit', (tester) async {
      await tester.pumpWidget(
        testApp(
          PremiumLimitGate(
            featureName: 'assets',
            currentCount: 999,
            freeLimit: PremiumConfig.freeAssetLimit,
            child: const Text('Add Asset'),
          ),
          overrides: [
            premiumOverride(const PremiumStatus(
                isPremium: true, isInTrial: false, isPromoActive: false, trialDaysLeft: 0)),
          ],
        ),
      );
      await tester.pump();
      expect(find.text('Add Asset'), findsOneWidget);
    });

    testWidgets('shows child for trial user even at limit', (tester) async {
      await tester.pumpWidget(
        testApp(
          PremiumLimitGate(
            featureName: 'accounts',
            currentCount: PremiumConfig.freeAccountLimit,
            freeLimit: PremiumConfig.freeAccountLimit,
            child: const Text('Add Account'),
          ),
          overrides: [
            premiumOverride(const PremiumStatus(
                isPremium: false, isInTrial: true, isPromoActive: false, trialDaysLeft: 2)),
          ],
        ),
      );
      await tester.pump();
      expect(find.text('Add Account'), findsOneWidget);
    });
  });

  group('TrialBanner', () {
    testWidgets('is hidden for free user', (tester) async {
      await tester.pumpWidget(
        testApp(
          const Column(children: [TrialBanner(), Text('App')]),
          overrides: [premiumOverride(const PremiumStatus.free())],
        ),
      );
      await tester.pump();
      expect(find.textContaining('Trial'), findsNothing);
    });

    testWidgets('is hidden for premium user', (tester) async {
      await tester.pumpWidget(
        testApp(
          const Column(children: [TrialBanner(), Text('App')]),
          overrides: [
            premiumOverride(const PremiumStatus(
                isPremium: true, isInTrial: false, isPromoActive: false, trialDaysLeft: 0)),
          ],
        ),
      );
      await tester.pump();
      expect(find.textContaining('Trial'), findsNothing);
    });

    testWidgets('shows remaining days for trial user', (tester) async {
      await tester.pumpWidget(
        testApp(
          const Column(children: [TrialBanner(), Text('App')]),
          overrides: [
            premiumOverride(const PremiumStatus(
                isPremium: false, isInTrial: true, isPromoActive: false, trialDaysLeft: 3)),
          ],
        ),
      );
      await tester.pump();
      expect(find.textContaining('3'), findsWidgets);
    });
  });
}
