import 'package:flutter_test/flutter_test.dart';
import 'package:lifeflow/data/models/bill.dart';
import 'package:lifeflow/features/bills/bill_schedule.dart';

void main() {
  group('recurrenceMonths', () {
    test('maps each recurrence to its cycle length in months', () {
      expect(recurrenceMonths(BillRecurrence.oneTime), 0);
      expect(recurrenceMonths(BillRecurrence.monthly), 1);
      expect(recurrenceMonths(BillRecurrence.everyTwoMonths), 2);
      expect(recurrenceMonths(BillRecurrence.everyThreeMonths), 3);
      expect(recurrenceMonths(BillRecurrence.everyFourMonths), 4);
      expect(recurrenceMonths(BillRecurrence.everySixMonths), 6);
      expect(recurrenceMonths(BillRecurrence.yearly), 12);
    });
  });

  group('addMonthsClamped', () {
    test('adds whole months when the day exists in the target month', () {
      expect(
        addMonthsClamped(DateTime(2026, 6, 5), 3),
        DateTime(2026, 9, 5),
      );
    });

    test('clamps day 31 to the last day of a shorter target month', () {
      // Jan 31 + 1 month → Feb 28 (2026 is not a leap year), not Mar 3.
      expect(
        addMonthsClamped(DateTime(2026, 1, 31), 1),
        DateTime(2026, 2, 28),
      );
    });

    test('clamps to Feb 29 in a leap year', () {
      expect(
        addMonthsClamped(DateTime(2028, 1, 31), 1),
        DateTime(2028, 2, 29),
      );
    });

    test('clamps day 31 to 30 for a 30-day month', () {
      // Mar 31 + 1 month → Apr 30.
      expect(
        addMonthsClamped(DateTime(2026, 3, 31), 1),
        DateTime(2026, 4, 30),
      );
    });

    test('rolls the year forward when months cross December', () {
      expect(
        addMonthsClamped(DateTime(2026, 11, 15), 4),
        DateTime(2027, 3, 15),
      );
    });

    test('handles negative months, rolling the year back', () {
      expect(
        addMonthsClamped(DateTime(2026, 2, 15), -3),
        DateTime(2025, 11, 15),
      );
    });

    test('clamps correctly when stepping backwards into a shorter month', () {
      // Mar 31 - 1 month → Feb 28.
      expect(
        addMonthsClamped(DateTime(2026, 3, 31), -1),
        DateTime(2026, 2, 28),
      );
    });

    test('yearly step preserves month and day', () {
      expect(
        addMonthsClamped(DateTime(2026, 7, 20), 12),
        DateTime(2027, 7, 20),
      );
    });

    test('preserves the time of day', () {
      expect(
        addMonthsClamped(DateTime(2026, 6, 10, 9, 30), 1),
        DateTime(2026, 7, 10, 9, 30),
      );
    });
  });

  group('nextBillDueDate', () {
    test('rent paid in June with a quarterly cycle falls due in September', () {
      // The user doubt: "3 months or 4 months?" — June → September is 3 steps.
      expect(
        nextBillDueDate(DateTime(2026, 6, 1), BillRecurrence.everyThreeMonths),
        DateTime(2026, 9, 1),
      );
    });

    test('a four-month cycle from June falls due in October', () {
      expect(
        nextBillDueDate(DateTime(2026, 6, 1), BillRecurrence.everyFourMonths),
        DateTime(2026, 10, 1),
      );
    });

    test('monthly cycle from a 31st due date clamps in February', () {
      expect(
        nextBillDueDate(DateTime(2026, 1, 31), BillRecurrence.monthly),
        DateTime(2026, 2, 28),
      );
    });
  });

  group('previousBillDueDate', () {
    test('is the inverse of nextBillDueDate for mid-month dates', () {
      final start = DateTime(2026, 6, 15);
      final next =
          nextBillDueDate(start, BillRecurrence.everyThreeMonths);
      expect(
        previousBillDueDate(next, BillRecurrence.everyThreeMonths),
        start,
      );
    });
  });
}
