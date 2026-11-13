import 'package:flutter_test/flutter_test.dart';
import 'package:lifeflow/core/utils/duplicate_transactions.dart';
import 'package:lifeflow/data/models/transaction.dart';

// Cases taken from real backups: an old merge left "with account / without
// account" pairs, and a recurring rule saved twice auto-generated every
// monthly expense twice.
void main() {
  var nextId = 1;
  Transaction tx({
    required DateTime date,
    double amount = 560,
    String? note = 'Amount for Amma,Appa and Mama (Auto-generated)',
    int? accountId,
    int categoryId = 5,
    TransactionType type = TransactionType.expense,
  }) =>
      Transaction()
        ..id = nextId++
        ..uid = 'u$nextId'
        ..type = type
        ..date = date
        ..amount = amount
        ..currency = 'AED'
        ..categoryId = categoryId
        ..scope = TransactionScope.personal
        ..note = note
        ..accountId = accountId
        ..createdAt = DateTime(2026)
        ..updatedAt = DateTime(2026);

  group('findDuplicateGroups', () {
    test('account / no-account pair: keeps the one with the account', () {
      final withAcc = tx(
          date: DateTime(2026, 7, 3, 19, 44), amount: 29.98,
          note: 'KMT Hyper Market', accountId: 2);
      final noAcc = tx(
          date: DateTime(2026, 7, 3, 19, 44), amount: 29.98,
          note: 'KMT Hyper Market');
      final groups = findDuplicateGroups([noAcc, withAcc]);

      expect(groups, hasLength(1));
      expect(groups.first.items.first.id, withAcc.id);
      expect(groups.first.suggestedRemovals, {noAcc.id});
    });

    test('doubled auto-generated entry: one copy pre-ticked', () {
      final a = tx(date: DateTime(2026, 6, 5));
      final b = tx(date: DateTime(2026, 6, 5));
      final groups = findDuplicateGroups([a, b]);

      expect(groups.single.suggestedRemovals, {b.id});
    });

    test('identical manual purchases are listed but NOT pre-ticked', () {
      final c1 = tx(date: DateTime(2026, 5, 1), amount: 14, note: 'Coffee',
          accountId: 2);
      final c2 = tx(date: DateTime(2026, 5, 1), amount: 14, note: 'Coffee',
          accountId: 2);
      final groups = findDuplicateGroups([c1, c2]);

      expect(groups.single.items, hasLength(2));
      expect(groups.single.suggestedRemovals, isEmpty);
    });

    test('different day, amount, note or category is not a duplicate', () {
      final base = tx(date: DateTime(2026, 6, 5));
      final groups = findDuplicateGroups([
        base,
        tx(date: DateTime(2026, 7, 5)),
        tx(date: DateTime(2026, 6, 5), amount: 561),
        tx(date: DateTime(2026, 6, 5), note: 'Something else'),
        tx(date: DateTime(2026, 6, 5), categoryId: 9),
      ]);
      expect(groups, isEmpty);
    });

    test('income and expense with same values are not grouped', () {
      final groups = findDuplicateGroups([
        tx(date: DateTime(2026, 6, 5), type: TransactionType.income),
        tx(date: DateTime(2026, 6, 5)),
      ]);
      expect(groups, isEmpty);
    });
  });

  group('sameGeneratedEntry (recurring guard)', () {
    test('same day, amount and note match even with another account', () {
      expect(
        sameGeneratedEntry(
          tx(date: DateTime(2026, 9, 15), accountId: 1),
          tx(date: DateTime(2026, 9, 15, 10)),
        ),
        isTrue,
      );
    });

    test('next month is a new occurrence', () {
      expect(
        sameGeneratedEntry(
          tx(date: DateTime(2026, 9, 15)),
          tx(date: DateTime(2026, 10, 15)),
        ),
        isFalse,
      );
    });
  });
}
