import 'package:flutter_test/flutter_test.dart';
import 'package:lifeflow/data/models/transaction.dart';
import 'package:lifeflow/features/money/month_report.dart';

import '../widget/helpers/test_helpers.dart';

Transaction _tx(
  double amount, {
  TransactionType type = TransactionType.expense,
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
    ..categoryId = categoryId
    ..isPending = pending
    ..categorySplits = splits;
}

void main() {
  final nov = DateTime(2026, 11);
  final midNov = DateTime(2026, 11, 14);

  MonthReport compute(
    List<Transaction> txs, {
    Set<int> filter = const {},
    DateTime? now,
  }) => MonthReport.compute(
    transactions: txs,
    month: nov,
    currency: 'AED',
    selectedCategoryIds: filter,
    now: now ?? midNov,
  );

  test('totals income, expense, balance and savings rate', () {
    final r = compute([
      _tx(1000, type: TransactionType.income),
      _tx(300),
      _tx(100, categoryId: 2),
    ]);
    expect(r.income, 1000);
    expect(r.expense, 400);
    expect(r.balance, 600);
    expect(r.savingsRate, 60);
  });

  test('leaves out pending, other currencies and other months', () {
    final r = compute([
      _tx(100),
      _tx(50, pending: true),
      _tx(50, currency: 'USD'),
      _tx(50, date: DateTime(2026, 12, 1)),
    ]);
    expect(r.expense, 100);
    expect(r.previousExpense, 0);
  });

  test('categories largest first; split transactions count per split', () {
    final r = compute([
      _tx(50, categoryId: 1),
      _tx(
        300,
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
    expect(r.categories.map((e) => e.key), [2, 1]);
    expect(r.categories.map((e) => e.value), [200, 150]);
  });

  test('category filter limits expense but keeps the full list', () {
    final r = compute(
      [
        _tx(1000, type: TransactionType.income),
        _tx(300, categoryId: 1),
        _tx(100, categoryId: 2),
      ],
      filter: {2},
    );
    expect(r.isFiltered, isTrue);
    expect(r.expense, 100);
    expect(r.income, 1000);
    expect(r.categories.map((e) => e.key), [2]);
    expect(r.allCategories.map((e) => e.key), [1, 2]);
  });

  test('compares with the month before (same filter)', () {
    final r = compute(
      [
        _tx(80),
        _tx(100, date: DateTime(2026, 10, 20)),
        _tx(500, categoryId: 2, date: DateTime(2026, 10, 3)),
      ],
      filter: {1},
    );
    expect(r.previousExpense, 100);
    expect(r.changeVsPrevious, closeTo(-20, 0.001));
  });

  test('no comparison when the month before had no spending', () {
    expect(compute([_tx(80)]).changeVsPrevious, isNull);
  });

  test('daily average uses days so far for the current month', () {
    final r = compute([_tx(140)], now: midNov);
    expect(r.days, 14);
    expect(r.dailyAverage, 10);
  });

  test('daily average uses the whole month for a past month', () {
    final r = compute([_tx(300)], now: DateTime(2027, 1, 5));
    expect(r.days, 30);
    expect(r.dailyAverage, 10);
  });

  test('currenciesIn puts the default currency first', () {
    final list = MonthReport.currenciesIn(
      [_tx(1, currency: 'USD'), _tx(1), _tx(1, currency: 'EUR')],
      nov,
      defaultCurrency: 'AED',
    );
    expect(list, ['AED', 'EUR', 'USD']);
  });
}
