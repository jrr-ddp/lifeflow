import 'package:flutter_test/flutter_test.dart';
import 'package:lifeflow/features/recurring/recurring_controller.dart';
import 'package:lifeflow/data/models/recurring_transaction.dart';
import 'package:lifeflow/data/models/transaction.dart';

// NOTE ON TEST STRATEGY:
// Unlike TasksController/BillsController/AccountsController, RecurringController
// does NOT accept its repository via constructor injection — it hardcodes
// `final _recurringRepo = RecurringTransactionRepository();` as a private field.
// That means a mocktail Mock cannot be substituted for the repository without
// modifying recurring_controller.dart itself, which is out of scope here (this
// task only adds test coverage, it does not change production code).
//
// So instead of mocking, these tests exercise:
//   1. The controller's pure, DB-free logic: RecurringState.activeRecurring /
//      inactiveRecurring filtering+sorting, and initial state.
//   2. The controller's real error-handling path. In this unit-test environment
//      Isar is never opened (IsarService.open() is only called from app startup),
//      so `IsarService.db` throws a StateError synchronously the moment any
//      repository method touches it. Every RecurringController method wraps its
//      repository call in try/catch, so this failure deterministically exercises
//      the catch branch — which is real, observable controller behavior, not a
//      simulated one.
//
// FINDING (reported, not fixed): RecurringController's lack of constructor
// injection is inconsistent with the rest of the codebase and blocks "happy
// path" unit testing (load succeeds / toggle succeeds / delete succeeds) without
// either touching a real Isar database or modifying the controller to accept an
// injected repository.

RecurringTransaction _makeRecurring({
  int id = 1,
  bool isActive = true,
  DateTime? nextDueDate,
  bool requiresConfirmation = false,
}) {
  final now = DateTime.now();
  return RecurringTransaction()
    ..id = id
    ..uid = 'uid-$id'
    ..title = 'Recurring $id'
    ..amount = 100
    ..currency = 'AED'
    ..categoryId = 1
    ..type = TransactionType.expense
    ..scope = TransactionScope.personal
    ..frequency = RecurringFrequency.monthly
    ..startDate = DateTime(2025, 1, 1)
    ..nextDueDate = nextDueDate
    ..isActive = isActive
    ..requiresConfirmation = requiresConfirmation
    ..createdAt = now
    ..updatedAt = now;
}

void main() {
  // ── initial state ─────────────────────────────────────────────────────────
  group('RecurringController initial state', () {
    test('starts with empty recurring list, not loading, no error', () {
      final controller = RecurringController();

      expect(controller.state.recurring, isEmpty);
      expect(controller.state.isLoading, isFalse);
      expect(controller.state.error, isNull);
    });
  });

  // ── RecurringState.activeRecurring / inactiveRecurring ───────────────────────
  // This is the controller's own filtering+sorting logic (used to drive the
  // Active/Inactive tabs and the pause/resume "Active" switch), and it needs no
  // repository at all, so it's fully testable without mocking.
  group('RecurringState.activeRecurring', () {
    test('includes only isActive items', () {
      final active = _makeRecurring(id: 1, isActive: true);
      final paused = _makeRecurring(id: 2, isActive: false);
      final state = RecurringState(recurring: [active, paused]);

      expect(state.activeRecurring.map((r) => r.id), [1]);
    });

    test('sorts by nextDueDate ascending', () {
      final later = _makeRecurring(
        id: 1,
        isActive: true,
        nextDueDate: DateTime(2026, 9, 20),
      );
      final sooner = _makeRecurring(
        id: 2,
        isActive: true,
        nextDueDate: DateTime(2026, 9, 10),
      );
      final state = RecurringState(recurring: [later, sooner]);

      expect(state.activeRecurring.map((r) => r.id), [2, 1]);
    });

    test('treats a null nextDueDate as far in the future (sorts last)', () {
      final noDate = _makeRecurring(id: 1, isActive: true, nextDueDate: null);
      final withDate = _makeRecurring(
        id: 2,
        isActive: true,
        nextDueDate: DateTime(2026, 1, 1),
      );
      final state = RecurringState(recurring: [noDate, withDate]);

      expect(state.activeRecurring.map((r) => r.id), [2, 1]);
    });
  });

  group('RecurringState.inactiveRecurring', () {
    test('includes only paused (isActive == false) items, sorted', () {
      final active = _makeRecurring(id: 1, isActive: true);
      final pausedLater = _makeRecurring(
        id: 2,
        isActive: false,
        nextDueDate: DateTime(2026, 10, 1),
      );
      final pausedSooner = _makeRecurring(
        id: 3,
        isActive: false,
        nextDueDate: DateTime(2026, 9, 1),
      );
      final state = RecurringState(
        recurring: [active, pausedLater, pausedSooner],
      );

      expect(state.inactiveRecurring.map((r) => r.id), [3, 2]);
    });
  });

  group('RecurringState.copyWith', () {
    test('error is not preserved unless explicitly passed', () {
      final withError = RecurringState(error: 'boom');
      final cleared = withError.copyWith(isLoading: true);

      // copyWith's `error` param is not defaulted to `this.error` — omitting it
      // always resets to null. Documented here as observed behavior.
      expect(cleared.error, isNull);
    });
  });

  // ── Repository-backed methods: real error-handling behavior ─────────────────
  group('RecurringController.loadData', () {
    test(
      'sets isLoading true synchronously, then catches the repository '
      'failure into state.error and leaves the list empty',
      () async {
        final controller = RecurringController();

        final future = controller.loadData();
        expect(controller.state.isLoading, isTrue);

        await future;

        expect(controller.state.isLoading, isFalse);
        expect(controller.state.error, isNotNull);
        expect(controller.state.recurring, isEmpty);
      },
    );
  });

  group('RecurringController.toggleActive', () {
    test('surfaces the repository failure as state.error', () async {
      final controller = RecurringController();

      await controller.toggleActive(1);

      expect(controller.state.error, isNotNull);
    });
  });

  group('RecurringController.deleteRecurring', () {
    test('surfaces the repository failure as state.error', () async {
      final controller = RecurringController();

      await controller.deleteRecurring(1);

      expect(controller.state.error, isNotNull);
    });
  });

  group('RecurringController.generateDueTransactions', () {
    test('returns 0 and surfaces the repository failure as state.error', () async {
      final controller = RecurringController();

      final count = await controller.generateDueTransactions();

      expect(count, 0);
      expect(controller.state.error, isNotNull);
    });
  });
}
