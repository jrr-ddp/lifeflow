import 'package:flutter_test/flutter_test.dart';
import 'package:lifeflow/features/bills/bills_controller.dart';
import 'package:lifeflow/data/models/bill.dart';

Bill _makeBill({
  required BillStatus status,
  required DateTime nextDueDate,
  DateTime? lastPaidAt,
}) {
  final bill = Bill()
    ..uid =
        'uid-${DateTime.now().microsecondsSinceEpoch}-${nextDueDate.millisecondsSinceEpoch}'
    ..name = 'Test Bill'
    ..amount = 100
    ..currency = 'AED'
    ..categoryId = 1
    ..dueDate = nextDueDate
    ..nextDueDate = nextDueDate
    ..recurrence = BillRecurrence.monthly
    ..status = status
    ..lastPaidAt = lastPaidAt
    ..createdAt = DateTime.now()
    ..updatedAt = DateTime.now();
  return bill;
}

void main() {
  final today = DateTime.now();
  final todayOnly = DateTime(today.year, today.month, today.day);
  final tomorrow = todayOnly.add(const Duration(days: 1));
  final yesterday = todayOnly.subtract(const Duration(days: 1));

  // ── upcomingBills ────────────────────────────────────────────────────────────
  group('BillsState.upcomingBills', () {
    test('includes pending bill due today', () {
      final bill = _makeBill(
        status: BillStatus.pending,
        nextDueDate: todayOnly,
      );
      final state = BillsState(bills: [bill]);
      expect(state.upcomingBills, contains(bill));
    });

    test('includes pending bill due in the future', () {
      final bill = _makeBill(status: BillStatus.pending, nextDueDate: tomorrow);
      final state = BillsState(bills: [bill]);
      expect(state.upcomingBills, contains(bill));
    });

    test('excludes overdue bill from upcoming', () {
      final bill = _makeBill(
        status: BillStatus.overdue,
        nextDueDate: yesterday,
      );
      final state = BillsState(bills: [bill]);
      expect(state.upcomingBills, isEmpty);
    });

    test('excludes paid bill from upcoming', () {
      final bill = _makeBill(
        status: BillStatus.paid,
        nextDueDate: tomorrow,
        lastPaidAt: today,
      );
      final state = BillsState(bills: [bill]);
      expect(state.upcomingBills, isEmpty);
    });

    test('sorts upcoming bills by due date ascending', () {
      final bill1 = _makeBill(
        status: BillStatus.pending,
        nextDueDate: tomorrow,
      );
      final bill2 = _makeBill(
        status: BillStatus.pending,
        nextDueDate: tomorrow.add(const Duration(days: 5)),
      );
      final state = BillsState(bills: [bill2, bill1]);
      expect(state.upcomingBills.first, bill1);
    });
  });

  // ── overdueBills ─────────────────────────────────────────────────────────────
  group('BillsState.overdueBills', () {
    test('includes bill with overdue status', () {
      final bill = _makeBill(
        status: BillStatus.overdue,
        nextDueDate: yesterday,
      );
      final state = BillsState(bills: [bill]);
      expect(state.overdueBills, contains(bill));
    });

    test('includes pending bill past due date', () {
      final bill = _makeBill(
        status: BillStatus.pending,
        nextDueDate: yesterday,
      );
      final state = BillsState(bills: [bill]);
      expect(state.overdueBills, contains(bill));
    });

    test('excludes future pending bill', () {
      final bill = _makeBill(status: BillStatus.pending, nextDueDate: tomorrow);
      final state = BillsState(bills: [bill]);
      expect(state.overdueBills, isEmpty);
    });

    test('excludes paid bills', () {
      final bill = _makeBill(
        status: BillStatus.paid,
        nextDueDate: yesterday,
        lastPaidAt: today,
      );
      final state = BillsState(bills: [bill]);
      expect(state.overdueBills, isEmpty);
    });
  });

  // ── paidBills ────────────────────────────────────────────────────────────────
  group('BillsState.paidBills', () {
    test('includes paid bills', () {
      final bill = _makeBill(
        status: BillStatus.paid,
        nextDueDate: yesterday,
        lastPaidAt: today,
      );
      final state = BillsState(bills: [bill]);
      expect(state.paidBills.single.uid, bill.uid);
      expect(state.paidBills.single.lastPaidAt, today);
    });

    test('excludes bills never paid', () {
      final bill = _makeBill(status: BillStatus.pending, nextDueDate: tomorrow);
      final state = BillsState(bills: [bill]);
      expect(state.paidBills, isEmpty);
    });

    test('sorts paid bills by lastPaidAt descending', () {
      final bill1 = _makeBill(
        status: BillStatus.paid,
        nextDueDate: yesterday,
        lastPaidAt: today.subtract(const Duration(days: 2)),
      );
      final bill2 = _makeBill(
        status: BillStatus.paid,
        nextDueDate: yesterday,
        lastPaidAt: today,
      );
      final state = BillsState(bills: [bill1, bill2]);
      expect(state.paidBills.first.uid, bill2.uid);
    });

    test('every payment of a repeating bill gets its own row', () {
      final rent =
          _makeBill(
              status: BillStatus.pending,
              nextDueDate: DateTime(2026, 12, 10),
            )
            ..recurrence = BillRecurrence.everyThreeMonths
            ..amount = 12705
            ..payments = [
              BillPayment(
                dueDate: DateTime(2026, 6, 10),
                paidAt: DateTime(2026, 6, 9),
                amount: 12705,
              ),
              BillPayment(
                dueDate: DateTime(2026, 9, 10),
                paidAt: DateTime(2026, 9, 10),
                amount: 12705,
              ),
            ];
      final rows = BillsState(bills: [rent]).paidBills;
      expect(rows.map((r) => r.nextDueDate), [
        DateTime(2026, 9, 10),
        DateTime(2026, 6, 10),
      ]);
      expect(rows.every((r) => r.status == BillStatus.paid), isTrue);
      expect(rows.every((r) => r.id == rent.id), isTrue);
      // The bill itself still waits for its December cheque.
      expect(rent.status, BillStatus.pending);
      expect(rent.nextDueDate, DateTime(2026, 12, 10));
    });
  });

  // ── copyWith ─────────────────────────────────────────────────────────────────
  group('BillsState.copyWith', () {
    test('preserves unchanged fields', () {
      final bill = _makeBill(status: BillStatus.pending, nextDueDate: tomorrow);
      final state = BillsState(bills: [bill], isLoading: true);
      final updated = state.copyWith(isLoading: false);
      expect(updated.bills, contains(bill));
      expect(updated.isLoading, isFalse);
    });
  });
}
