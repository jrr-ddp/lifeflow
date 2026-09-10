import 'package:flutter_test/flutter_test.dart';
import 'package:lifeflow/features/dashboard/dashboard_breakdown.dart';
import 'package:lifeflow/data/models/transaction.dart';

Transaction _tx({
  required TransactionType type,
  int categoryId = 1,
  double amount = 100,
  String currency = 'AED',
  bool isPending = false,
  List<CategorySplit>? splits,
}) {
  return Transaction()
    ..uid = 'uid-${DateTime.now().microsecondsSinceEpoch}-$categoryId-$amount'
    ..type = type
    ..amount = amount
    ..currency = currency
    ..date = DateTime(2025, 6, 15)
    ..scope = TransactionScope.personal
    ..categoryId = categoryId
    ..isPending = isPending
    ..categorySplits = splits
    ..createdAt = DateTime.now()
    ..updatedAt = DateTime.now();
}

CategorySplit _split(int categoryId, double amount) {
  return CategorySplit()
    ..categoryId = categoryId
    ..amount = amount;
}

const _names = {1: 'Groceries', 2: 'Rent', 3: 'Salary', 4: 'Transport'};

void main() {
  group('buildCategoryBreakdown', () {
    test('groups by category and sorts by amount descending', () {
      final rows = buildCategoryBreakdown(
        transactions: [
          _tx(type: TransactionType.expense, categoryId: 1, amount: 100),
          _tx(type: TransactionType.expense, categoryId: 1, amount: 50),
          _tx(type: TransactionType.expense, categoryId: 2, amount: 400),
          _tx(type: TransactionType.expense, categoryId: 4, amount: 30),
        ],
        type: TransactionType.expense,
        currencyCode: 'AED',
        categoryNamesById: _names,
      );

      expect(rows.map((r) => r.categoryId).toList(), [2, 1, 4]);
      expect(rows[0].name, 'Rent');
      expect(rows[0].amount, 400);
      expect(rows[1].amount, 150);
      expect(rows[2].amount, 30);
    });

    test('fraction is each row amount over the grand total', () {
      final rows = buildCategoryBreakdown(
        transactions: [
          _tx(type: TransactionType.expense, categoryId: 1, amount: 75),
          _tx(type: TransactionType.expense, categoryId: 2, amount: 25),
        ],
        type: TransactionType.expense,
        currencyCode: 'AED',
        categoryNamesById: _names,
      );

      expect(rows[0].fraction, closeTo(0.75, 1e-9));
      expect(rows[1].fraction, closeTo(0.25, 1e-9));
      expect(
        rows.fold<double>(0, (s, r) => s + r.fraction),
        closeTo(1.0, 1e-9),
      );
    });

    test('excludes the other transaction type', () {
      final rows = buildCategoryBreakdown(
        transactions: [
          _tx(type: TransactionType.expense, categoryId: 1, amount: 100),
          _tx(type: TransactionType.income, categoryId: 3, amount: 5000),
        ],
        type: TransactionType.income,
        currencyCode: 'AED',
        categoryNamesById: _names,
      );

      expect(rows, hasLength(1));
      expect(rows.single.categoryId, 3);
      expect(rows.single.amount, 5000);
    });

    test('excludes other currencies', () {
      final rows = buildCategoryBreakdown(
        transactions: [
          _tx(type: TransactionType.expense, categoryId: 1, amount: 100),
          _tx(
            type: TransactionType.expense,
            categoryId: 2,
            amount: 999,
            currency: 'USD',
          ),
        ],
        type: TransactionType.expense,
        currencyCode: 'AED',
        categoryNamesById: _names,
      );

      expect(rows, hasLength(1));
      expect(rows.single.categoryId, 1);
    });

    test('attributes split transactions per category without double-counting', () {
      final rows = buildCategoryBreakdown(
        transactions: [
          _tx(
            type: TransactionType.expense,
            categoryId: 1,
            amount: 300,
            splits: [_split(1, 200), _split(2, 100)],
          ),
        ],
        type: TransactionType.expense,
        currencyCode: 'AED',
        categoryNamesById: _names,
      );

      expect(rows.map((r) => r.categoryId).toList(), [1, 2]);
      expect(rows[0].amount, 200);
      expect(rows[1].amount, 100);
      expect(rows.fold<double>(0, (s, r) => s + r.amount), 300);
    });

    test('counts pending transactions (matches the summary card total)', () {
      final rows = buildCategoryBreakdown(
        transactions: [
          _tx(type: TransactionType.expense, categoryId: 1, amount: 100),
          _tx(
            type: TransactionType.expense,
            categoryId: 1,
            amount: 40,
            isPending: true,
          ),
        ],
        type: TransactionType.expense,
        currencyCode: 'AED',
        categoryNamesById: _names,
      );

      expect(rows.single.amount, 140);
    });

    test('falls back to "Uncategorised" for an unknown category id', () {
      final rows = buildCategoryBreakdown(
        transactions: [
          _tx(type: TransactionType.expense, categoryId: 99, amount: 10),
        ],
        type: TransactionType.expense,
        currencyCode: 'AED',
        categoryNamesById: _names,
      );

      expect(rows.single.name, 'Uncategorised');
    });

    test('returns an empty list when nothing matches', () {
      final rows = buildCategoryBreakdown(
        transactions: [
          _tx(type: TransactionType.income, categoryId: 3, amount: 5000),
        ],
        type: TransactionType.expense,
        currencyCode: 'AED',
        categoryNamesById: _names,
      );

      expect(rows, isEmpty);
    });
  });
}
