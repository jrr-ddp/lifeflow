// NOTE ON TEST APPROACH:
// Unlike TasksController / AccountsController / BillsController, ServicesController
// does NOT accept its repositories via constructor injection — it instantiates
// `AssetRepository()` and `ServiceRepository()` directly as private fields:
//
//   final _assetRepo = AssetRepository();
//   final _serviceRepo = ServiceRepository();
//
// AssetRepository/ServiceRepository are also concrete classes that call
// `IsarService.db` directly (no interface/seam). This means there is no way to
// substitute a mocktail Mock into ServicesController without modifying production
// code, which is out of scope here.
//
// Additionally, "create an asset", "create a service", and "mark complete" are
// NOT controller methods at all:
//   - Asset/service creation happens directly inside
//     add_edit_asset_screen.dart / add_edit_service_screen.dart, which each
//     instantiate `AssetRepository()` / `ServiceRepository()` themselves.
//   - "Mark complete" is a private method on ServicesScreen's State
//     (_showMarkServiceCompleteDialog) that mutates the ServiceRecord in place,
//     calls controller.updateService(), and then — ONLY if the service has a
//     cost > 0 AND the user confirms a follow-up "Create Expense?" dialog —
//     calls ServiceToMoneyAutomation.createExpenseFromService(), which itself
//     instantiates its own `TransactionRepository()`. None of this is reachable
//     through the controller either.
//
// So this file tests what's actually testable without touching lib/:
//   1. ServicesState's computed getters (assetsByGroup, servicesForAsset,
//      upcomingServices, overdueServices, copyWith) — the real business logic
//      the screen relies on for grouping/search/filtering — as pure unit tests.
//   2. ServicesController's try/catch/state-update contract on loadData,
//      updateService, deleteAsset, deleteService, exercised against the real
//      (deliberately un-opened) Isar-backed repositories: since IsarService.db
//      throws a StateError when Isar hasn't been opened, every repo call in a
//      fresh test process fails, letting us verify isLoading toggles correctly
//      and state.error gets populated via the controller's own catch blocks.
//
// See the test-writing report for the "mark complete creates an expense"
// help-manual claim verified by reading the code (it is NOT automatic —
// it's opt-in via a second confirmation dialog, gated on cost > 0).

import 'package:flutter_test/flutter_test.dart';
import 'package:lifeflow/features/services/services_controller.dart';
import 'package:lifeflow/data/models/asset.dart';
import 'package:lifeflow/data/models/service_record.dart';

Asset _makeAsset({int id = 1, String name = 'Car', AssetGroup group = AssetGroup.vehicle}) {
  return Asset()
    ..id = id
    ..uid = 'uid-$id'
    ..name = name
    ..group = group
    ..createdAt = DateTime.now()
    ..updatedAt = DateTime.now();
}

ServiceRecord _makeService({
  int id = 1,
  int assetId = 1,
  String serviceType = 'Oil Change',
  DateTime? lastServiceDate,
  DateTime? nextDueDate,
  int intervalDays = 0,
  double? cost,
  String? currency,
  String? notes,
}) {
  return ServiceRecord()
    ..id = id
    ..uid = 'uid-svc-$id'
    ..assetId = assetId
    ..serviceType = serviceType
    ..lastServiceDate = lastServiceDate ?? DateTime.now()
    ..intervalDays = intervalDays
    ..nextDueDate = nextDueDate
    ..cost = cost
    ..currency = currency
    ..notes = notes
    ..createdAt = DateTime.now()
    ..updatedAt = DateTime.now();
}

void main() {
  // ── ServicesState.assetsByGroup ─────────────────────────────────────────────
  group('ServicesState.assetsByGroup', () {
    test('groups assets by their AssetGroup', () {
      final state = ServicesState(
        assets: [
          _makeAsset(id: 1, name: 'Car', group: AssetGroup.vehicle),
          _makeAsset(id: 2, name: 'AC', group: AssetGroup.home),
          _makeAsset(id: 3, name: 'Motorbike', group: AssetGroup.vehicle),
        ],
      );

      final grouped = state.assetsByGroup;

      expect(grouped[AssetGroup.vehicle]?.length, 2);
      expect(grouped[AssetGroup.home]?.length, 1);
      expect(grouped.containsKey(AssetGroup.office), isFalse);
      expect(
        grouped[AssetGroup.vehicle]!.map((a) => a.name),
        containsAll(['Car', 'Motorbike']),
      );
    });

    test('returns empty map when there are no assets', () {
      final state = ServicesState();
      expect(state.assetsByGroup, isEmpty);
    });
  });

  // ── ServicesState.servicesForAsset ──────────────────────────────────────────
  group('ServicesState.servicesForAsset', () {
    test('filters services to only the given asset, sorted by lastServiceDate desc', () {
      final state = ServicesState(
        services: [
          _makeService(id: 1, assetId: 1, lastServiceDate: DateTime(2026, 1, 1)),
          _makeService(id: 2, assetId: 2, lastServiceDate: DateTime(2026, 6, 1)),
          _makeService(id: 3, assetId: 1, lastServiceDate: DateTime(2026, 3, 1)),
        ],
      );

      final result = state.servicesForAsset(1);

      expect(result.map((s) => s.id), [3, 1]); // newest lastServiceDate first
      expect(result.every((s) => s.assetId == 1), isTrue);
    });

    test('returns empty list when asset has no services', () {
      final state = ServicesState(services: [_makeService(id: 1, assetId: 1)]);
      expect(state.servicesForAsset(99), isEmpty);
    });
  });

  // ── ServicesState.upcomingServices / overdueServices ────────────────────────
  group('ServicesState.upcomingServices', () {
    test('only includes recurring services (nextDueDate set) due in the future', () {
      final now = DateTime.now();
      final state = ServicesState(
        services: [
          _makeService(id: 1, nextDueDate: now.add(const Duration(days: 5))),
          _makeService(id: 2, nextDueDate: now.add(const Duration(days: 1))),
          _makeService(id: 3, nextDueDate: null), // one-time — excluded
          _makeService(id: 4, nextDueDate: now.subtract(const Duration(days: 1))), // overdue — excluded
        ],
      );

      final result = state.upcomingServices;

      expect(result.map((s) => s.id), [2, 1]); // ascending by nextDueDate
    });

    test('is empty when all services are one-time', () {
      final state = ServicesState(
        services: [_makeService(id: 1, nextDueDate: null)],
      );
      expect(state.upcomingServices, isEmpty);
    });
  });

  group('ServicesState.overdueServices', () {
    test('only includes recurring services (nextDueDate set) that are past due', () {
      final now = DateTime.now();
      final state = ServicesState(
        services: [
          _makeService(id: 1, nextDueDate: now.subtract(const Duration(days: 10))),
          _makeService(id: 2, nextDueDate: now.subtract(const Duration(days: 1))),
          _makeService(id: 3, nextDueDate: null), // one-time — excluded
          _makeService(id: 4, nextDueDate: now.add(const Duration(days: 1))), // upcoming — excluded
        ],
      );

      final result = state.overdueServices;

      expect(result.map((s) => s.id), [1, 2]); // ascending by nextDueDate
    });

    test('is empty when nothing is overdue', () {
      final now = DateTime.now();
      final state = ServicesState(
        services: [_makeService(id: 1, nextDueDate: now.add(const Duration(days: 1)))],
      );
      expect(state.overdueServices, isEmpty);
    });
  });

  // ── ServicesState.copyWith ──────────────────────────────────────────────────
  group('ServicesState.copyWith', () {
    test('preserves fields not passed', () {
      final original = ServicesState(
        assets: [_makeAsset()],
        services: [_makeService()],
        isLoading: true,
      );

      final copy = original.copyWith(isLoading: false);

      expect(copy.assets, original.assets);
      expect(copy.services, original.services);
      expect(copy.isLoading, isFalse);
    });

    test('error is not preserved across a copyWith that omits it', () {
      // Matches the sibling controllers' convention (AccountsState, TasksState):
      // copyWith always resets `error` unless explicitly passed again.
      final withError = ServicesState(error: 'boom');
      final copy = withError.copyWith(isLoading: true);
      expect(copy.error, isNull);
    });
  });

  // ── ServicesController — initial state ──────────────────────────────────────
  group('ServicesController initial state', () {
    test('starts empty, not loading, no error', () {
      final controller = ServicesController();
      expect(controller.state.assets, isEmpty);
      expect(controller.state.services, isEmpty);
      expect(controller.state.isLoading, isFalse);
      expect(controller.state.error, isNull);
    });
  });

  // ── ServicesController — error-handling contract against the real repos ────
  // IsarService has deliberately NOT been opened in this test process, so every
  // repository call below fails with a StateError ("Isar has not been opened").
  // This exercises the controller's actual try/catch/state-update code, just
  // against a guaranteed-to-fail repo call rather than a mocked one.
  group('ServicesController error handling (real repos, Isar unopened)', () {
    test('loadData sets isLoading true then false, and populates error', () async {
      final controller = ServicesController();

      final future = controller.loadData();
      // isLoading flips true synchronously before the first await resolves.
      expect(controller.state.isLoading, isTrue);

      await future;

      expect(controller.state.isLoading, isFalse);
      expect(controller.state.error, isNotNull);
      expect(controller.state.error, contains('Isar'));
    });

    test('updateService sets error when the repository call fails', () async {
      final controller = ServicesController();
      final service = _makeService();

      await controller.updateService(service);

      expect(controller.state.error, isNotNull);
    });

    test('deleteAsset sets error when the repository call fails', () async {
      final controller = ServicesController();

      await controller.deleteAsset(1);

      expect(controller.state.error, isNotNull);
    });

    test('deleteService sets error when the repository call fails', () async {
      final controller = ServicesController();

      await controller.deleteService(1);

      expect(controller.state.error, isNotNull);
    });
  });
}
