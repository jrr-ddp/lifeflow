import 'package:flutter_test/flutter_test.dart';
import 'package:lifeflow/data/models/recurring_transaction.dart';
import 'package:lifeflow/data/repositories/recurring_transaction_repository.dart';

void main() {
  // calculateNextDueDate doesn't touch Isar, so it's safe to call directly.
  final repo = RecurringTransactionRepository();

  group('calculateNextDueDate — day-based frequencies', () {
    test('daily adds one day', () {
      expect(
        repo.calculateNextDueDate(DateTime(2026, 9, 10), RecurringFrequency.daily),
        DateTime(2026, 9, 11),
      );
    });

    test('daily rolls over a month boundary', () {
      expect(
        repo.calculateNextDueDate(DateTime(2026, 9, 30), RecurringFrequency.daily),
        DateTime(2026, 10, 1),
      );
    });

    test('weekly adds seven days', () {
      expect(
        repo.calculateNextDueDate(DateTime(2026, 9, 10), RecurringFrequency.weekly),
        DateTime(2026, 9, 17),
      );
    });

    test('biWeekly adds fourteen days', () {
      expect(
        repo.calculateNextDueDate(DateTime(2026, 9, 10), RecurringFrequency.biWeekly),
        DateTime(2026, 9, 24),
      );
    });
  });

  group('calculateNextDueDate — month-based frequencies', () {
    test('monthly adds one month', () {
      expect(
        repo.calculateNextDueDate(DateTime(2026, 6, 15), RecurringFrequency.monthly),
        DateTime(2026, 7, 15),
      );
    });

    test('quarterly steps 3 months (the June → September rent case)', () {
      // A salary/rent recurring set to "quarterly" and generated in June is
      // next due in September — a 3-month step, not 4.
      expect(
        repo.calculateNextDueDate(DateTime(2026, 6, 1), RecurringFrequency.quarterly),
        DateTime(2026, 9, 1),
      );
    });

    test('semiAnnually steps 6 months', () {
      expect(
        repo.calculateNextDueDate(DateTime(2026, 3, 5), RecurringFrequency.semiAnnually),
        DateTime(2026, 9, 5),
      );
    });

    test('yearly steps 12 months', () {
      expect(
        repo.calculateNextDueDate(DateTime(2026, 9, 10), RecurringFrequency.yearly),
        DateTime(2027, 9, 10),
      );
    });

    test('monthly clamps Jan 31 to Feb 28 in a non-leap year', () {
      expect(
        repo.calculateNextDueDate(DateTime(2026, 1, 31), RecurringFrequency.monthly),
        DateTime(2026, 2, 28),
      );
    });

    test('monthly clamps Jan 31 to Feb 29 in a leap year', () {
      expect(
        repo.calculateNextDueDate(DateTime(2028, 1, 31), RecurringFrequency.monthly),
        DateTime(2028, 2, 29),
      );
    });

    test('quarterly rolls the year forward past December', () {
      expect(
        repo.calculateNextDueDate(DateTime(2026, 11, 30), RecurringFrequency.quarterly),
        DateTime(2027, 2, 28),
      );
    });
  });
}
