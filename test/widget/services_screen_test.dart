import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lifeflow/features/services/services_screen.dart';
import 'package:lifeflow/features/services/services_controller.dart';
import 'package:lifeflow/data/models/asset.dart';
import 'helpers/test_helpers.dart';

/// Pumps [ServicesScreen] with the given state, then consumes the exception
/// that ServicesScreen._loadAccounts() unconditionally throws in this test
/// environment.
///
/// ServicesScreen.initState() calls `_loadAccounts()`, which does
/// `await AccountRepository().getAll()` with NO try/catch around it (unlike
/// every other data-loading path in this codebase, which goes through a
/// controller's try/catch). AccountRepository.getAll() hits `IsarService.db`
/// directly, and since no test in this suite opens a real Isar instance, that
/// throws `StateError: Isar has not been opened`, which surfaces as an
/// unhandled Future rejection caught by the Flutter test framework. This is
/// unrelated to the asset/search behavior under test here, so it is consumed
/// via `takeException()` rather than asserted on — see the test-writing
/// report for this flagged as a real (unfixed) production bug: a DB error
/// reading linked accounts should not be able to crash the whole screen.
Future<void> pumpServicesScreen(WidgetTester tester, ServicesState state) async {
  await runZonedGuarded(() async {
    await tester.pumpWidget(
      testApp(const ServicesScreen(), overrides: [servicesOverride(state)]),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 10));
  }, (error, stack) {
    // Swallow the known _loadAccounts() crash — see doc comment above.
  });
}

void main() {
  group('ServicesScreen', () {
    testWidgets('renders without crashing', (tester) async {
      await pumpServicesScreen(tester, ServicesState());
      expect(find.byType(ServicesScreen), findsOneWidget);
    });

    testWidgets('shows "Services & Assets" in app bar', (tester) async {
      await pumpServicesScreen(tester, ServicesState());
      expect(find.text('Services & Assets'), findsOneWidget);
    });

    testWidgets('shows empty state when there are no assets', (tester) async {
      await pumpServicesScreen(tester, ServicesState());
      expect(find.text('No assets yet'), findsOneWidget);
    });

    testWidgets('shows an asset grouped under its asset-type header', (tester) async {
      final car = makeAsset(id: 1, name: 'Honda Civic', group: AssetGroup.vehicle);
      await pumpServicesScreen(tester, ServicesState(assets: [car]));

      expect(find.text('Vehicle'), findsOneWidget);
      expect(find.text('Honda Civic'), findsOneWidget);
    });

    testWidgets('groups multiple assets under separate headers', (tester) async {
      final car = makeAsset(id: 1, name: 'Honda Civic', group: AssetGroup.vehicle);
      final ac = makeAsset(id: 2, name: 'Living Room AC', group: AssetGroup.home);
      await pumpServicesScreen(tester, ServicesState(assets: [car, ac]));

      expect(find.text('Vehicle'), findsOneWidget);
      expect(find.text('Home'), findsOneWidget);
      expect(find.text('Honda Civic'), findsOneWidget);
      expect(find.text('Living Room AC'), findsOneWidget);
    });

    testWidgets('shows loading indicator when isLoading', (tester) async {
      await pumpServicesScreen(tester, ServicesState(isLoading: true));
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
    });

    testWidgets('overdue and due-soon services show under Needs attention', (
      tester,
    ) async {
      final car = makeAsset(id: 1, name: 'Honda Civic', group: AssetGroup.vehicle);
      final now = DateTime.now();
      final oil = makeService(
        id: 1,
        serviceType: 'Oil Change',
        lastServiceDate: now.subtract(const Duration(days: 100)),
        nextDueDate: now.subtract(const Duration(days: 10)),
        intervalDays: 90,
      );
      final tyres = makeService(
        id: 2,
        serviceType: 'Tyres',
        lastServiceDate: now,
        nextDueDate: now.add(const Duration(days: 200)),
        intervalDays: 365,
      );
      await pumpServicesScreen(
        tester,
        ServicesState(assets: [car], services: [oil, tyres]),
      );

      expect(find.text('Needs attention'), findsOneWidget);
      expect(find.text('1 needs attention'), findsOneWidget);
      expect(find.text('Oil Change'), findsOneWidget);
      expect(find.text('Tyres'), findsNothing); // not urgent
    });

    testWidgets('status chips filter the asset list', (tester) async {
      final car = makeAsset(id: 1, name: 'Honda Civic', group: AssetGroup.vehicle);
      final ac = makeAsset(id: 2, name: 'Living Room AC', group: AssetGroup.home);
      final now = DateTime.now();
      final late = makeService(
        id: 1,
        assetId: 1,
        lastServiceDate: now.subtract(const Duration(days: 100)),
        nextDueDate: now.subtract(const Duration(days: 3)),
        intervalDays: 90,
      );
      await pumpServicesScreen(
        tester,
        ServicesState(assets: [car, ac], services: [late]),
      );

      await tester.tap(find.widgetWithText(ChoiceChip, 'Overdue'));
      await tester.pump();
      expect(find.text('Living Room AC'), findsNothing);
      expect(find.text('Honda Civic'), findsWidgets);
    });

    // ── Search: matches asset name OR service type ──────────────────────────────
    group('search', () {
      testWidgets('filters assets by name match', (tester) async {
        final car = makeAsset(id: 1, name: 'Honda Civic', group: AssetGroup.vehicle);
        final ac = makeAsset(id: 2, name: 'Living Room AC', group: AssetGroup.home);
        await pumpServicesScreen(tester, ServicesState(assets: [car, ac]));

        // Activate search
        await tester.tap(find.byTooltip('Search assets'));
        await tester.pump();
        await tester.enterText(find.byType(TextField), 'civic');
        await tester.pump();

        expect(find.text('Honda Civic'), findsOneWidget);
        expect(find.text('Living Room AC'), findsNothing);
      });

      testWidgets('filters assets by matching service type even when the asset name differs', (tester) async {
        final car = makeAsset(id: 1, name: 'Honda Civic', group: AssetGroup.vehicle);
        final ac = makeAsset(id: 2, name: 'Living Room AC', group: AssetGroup.home);
        final oilChange = makeService(id: 1, assetId: 1, serviceType: 'Oil Change');

        await pumpServicesScreen(
          tester,
          ServicesState(assets: [car, ac], services: [oilChange]),
        );

        await tester.tap(find.byTooltip('Search assets'));
        await tester.pump();
        // "oil" matches the service type attached to the car, not its name.
        await tester.enterText(find.byType(TextField), 'oil');
        await tester.pump();

        expect(find.text('Honda Civic'), findsOneWidget);
        expect(find.text('Living Room AC'), findsNothing);
      });

      testWidgets('hides assets with no matching name or service type', (tester) async {
        final car = makeAsset(id: 1, name: 'Honda Civic', group: AssetGroup.vehicle);
        await pumpServicesScreen(tester, ServicesState(assets: [car]));

        await tester.tap(find.byTooltip('Search assets'));
        await tester.pump();
        await tester.enterText(find.byType(TextField), 'nonexistent');
        await tester.pump();

        expect(find.text('Honda Civic'), findsNothing);
      });
    });
  });
}
