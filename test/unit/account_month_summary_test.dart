import 'package:flutter_test/flutter_test.dart';
import 'package:lifeflow/data/models/category.dart';
import 'package:lifeflow/data/models/transaction.dart';
import 'package:lifeflow/features/accounts/account_month_summary.dart';
import 'package:lifeflow/features/accounts/widgets/account_card.dart';

import '../widget/helpers/test_helpers.dart';

Category _cat(int id, String name) => Category()
  ..id = id
  ..name = name
  ..iconKey = 'category'
  ..type = CategoryType.money
  ..isCustom = false
  ..isFavorite = false
  ..createdAt = DateTime(2026)
  ..updatedAt = DateTime(2026);

Transaction _tx({
  int? accountId = 1,
  TransactionType type = TransactionType.expense,
  double amount = 100,
  int categoryId = 1,
  DateTime? date,
  String currency = 'AED',
  bool pending = false,
  List<CategorySplit>? splits,
}) {
  return makeTx(
      type: type,
      amount: amount,
      currency: currency,
      date: date ?? DateTime(2026, 11, 10),
    )
    ..accountId = accountId
    ..categoryId = categoryId
    ..isPending = pending
    ..categorySplits = splits;
}

void main() {
  final account = makeAccount(id: 1, currency: 'AED');
  final cats = {1: _cat(1, 'Food'), 2: _cat(2, 'Fuel'), 3: _cat(3, 'Rent')};
  final month = DateTime(2026, 11);

  AccountMonthSummary compute(List<Transaction> txs) =>
      AccountMonthSummary.compute(
        account: account,
        month: month,
        transactions: txs,
        categoriesById: cats,
      );

  group('AccountMonthSummary.compute', () {
    test('adds up money out and money in for this account only', () {
      final s = compute([
        _tx(amount: 100),
        _tx(amount: 50, categoryId: 2),
        _tx(type: TransactionType.income, amount: 1000),
        _tx(accountId: 2, amount: 999), // other account
        _tx(accountId: null, amount: 999), // no account
      ]);
      expect(s.spent, 150);
      expect(s.received, 1000);
      expect(s.transactionCount, 3);
    });

    test('skips pending, other-currency and other-month entries', () {
      final s = compute([
        _tx(amount: 100),
        _tx(amount: 70, pending: true),
        _tx(amount: 70, currency: 'USD'),
        _tx(amount: 70, date: DateTime(2026, 10, 31, 23, 59)),
        _tx(amount: 70, date: DateTime(2026, 12, 1)),
      ]);
      expect(s.spent, 100);
      expect(s.transactionCount, 1);
    });

    test('category breakdown is largest first, with names', () {
      final s = compute([
        _tx(amount: 30, categoryId: 1),
        _tx(amount: 200, categoryId: 3),
        _tx(amount: 20, categoryId: 1),
      ]);
      expect(s.categories.map((c) => c.name), ['Rent', 'Food']);
      expect(s.categories.map((c) => c.amount), [200, 50]);
    });

    test('split transactions count per split, not under the first one', () {
      final s = compute([
        _tx(
          amount: 300,
          categoryId: 1,
          splits: [
            CategorySplit()
              ..categoryId = 1
              ..amount = 100,
            CategorySplit()
              ..categoryId = 2
              ..amount = 200,
          ],
        ),
      ]);
      expect(s.spent, 300);
      expect(s.categories.map((c) => c.name), ['Fuel', 'Food']);
      expect(s.categories.map((c) => c.amount), [200, 100]);
    });

    test('unknown category falls back to "Other"', () {
      final s = compute([_tx(categoryId: 42)]);
      expect(s.categories.single.name, 'Other');
    });
  });

  group('maskedAccountNumber', () {
    test('shows only the last digits', () {
      expect(maskedAccountNumber('4821'), '••••  ••••  ••••  4821');
    });

    test('is null when there are no digits', () {
      expect(maskedAccountNumber(null), isNull);
      expect(maskedAccountNumber(''), isNull);
      expect(maskedAccountNumber(' - '), isNull);
    });
  });
}
