import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lifeflow/app/theme/lifeflow_theme.dart';
import 'package:lifeflow/core/widgets/module_tab_bar.dart';
import 'package:lifeflow/data/models/recurring_transaction.dart';
import 'package:lifeflow/data/models/transaction.dart';
import 'package:lifeflow/features/money/recurring_transactions_tab.dart';
import 'package:lifeflow/features/money/widgets/money_list_parts.dart';
import 'package:lifeflow/features/recurring/widgets/recurring_preview.dart';

import 'helpers/test_helpers.dart';

Transaction _tx(
  int id,
  DateTime date,
  double amount, {
  TransactionType type = TransactionType.expense,
  int categoryId = 1,
  String currency = 'AED',
  String? note,
  List<CategorySplit>? splits,
}) => Transaction()
  ..id = id
  ..uid = 't$id'
  ..type = type
  ..date = date
  ..amount = amount
  ..currency = currency
  ..categoryId = categoryId
  ..categorySplits = splits
  ..scope = TransactionScope.personal
  ..note = note
  ..createdAt = date
  ..updatedAt = date;

RecurringTransaction _rec(
  double amount,
  RecurringFrequency f, {
  TransactionType type = TransactionType.expense,
  String currency = 'AED',
}) => RecurringTransaction()
  ..uid = 'r'
  ..title = 'x'
  ..amount = amount
  ..currency = currency
  ..categoryId = 1
  ..type = type
  ..scope = TransactionScope.personal
  ..frequency = f
  ..startDate = DateTime(2026, 1, 1)
  ..isActive = true
  ..createdAt = DateTime(2026, 1, 1)
  ..updatedAt = DateTime(2026, 1, 1);

Widget _host(Widget child, {double width = 411, double textScale = 1}) =>
    MaterialApp(
      theme: LifeFlowTheme.lightTheme,
      home: MediaQuery(
        data: MediaQueryData(
          size: Size(width, 1000),
          textScaler: TextScaler.linear(textScale),
        ),
        child: Scaffold(
          body: SingleChildScrollView(
            child: Center(
              child: SizedBox(width: width - 32, child: child),
            ),
          ),
        ),
      ),
    );

void main() {
  setUpAll(loadRealisticFont);
  final colors = LifeFlowPalette.moneyLight;

  group('helpers', () {
    test('groups by calendar day, newest first order kept', () {
      final groups = groupTransactionsByDay([
        _tx(1, DateTime(2026, 11, 14, 20), 5),
        _tx(2, DateTime(2026, 11, 14, 8), 6),
        _tx(3, DateTime(2026, 11, 12, 9), 7),
      ]);
      expect(groups.length, 2);
      expect(groups[0].$1, DateTime(2026, 11, 14));
      expect(groups[0].$2.map((t) => t.id), [1, 2]);
      expect(groups[1].$2.single.id, 3);
    });

    test('day labels', () {
      final now = DateTime(2026, 11, 14, 10);
      expect(moneyDayLabel(DateTime(2026, 11, 14), now), 'Today');
      expect(moneyDayLabel(DateTime(2026, 11, 13), now), 'Yesterday');
      expect(moneyDayLabel(DateTime(2026, 11, 11), now), 'Wed, 11 Nov');
      expect(moneyDayLabel(DateTime(2025, 11, 11), now), 'Tue, 11 Nov 2025');
    });

    test('days so far for the daily average', () {
      final now = DateTime(2026, 11, 14);
      expect(daysSoFar(DateTime(2026, 11), now), 14);
      expect(daysSoFar(DateTime(2026, 10), now), 31);
      expect(daysSoFar(DateTime(2026, 12), now), isNull);
    });

    test('recurring monthly estimate per currency', () {
      final t = monthlyRecurringTotals([
        _rec(1200, RecurringFrequency.yearly),
        _rec(100, RecurringFrequency.weekly),
        _rec(5000, RecurringFrequency.monthly, type: TransactionType.income),
        _rec(999, RecurringFrequency.monthly, currency: 'USD'),
      ], 'AED');
      expect(t.income, 5000);
      expect(t.expense, closeTo(100 + 100 * 52 / 12, 1e-9));
    });
  });

  testWidgets('tab bar switches tabs and shows counts', (tester) async {
    final controller = TabController(length: 3, vsync: const TestVSync());
    await tester.pumpWidget(
      _host(
        ModuleTabBar(
          controller: controller,
          tabs: const [
            ModuleTab(
              icon: Icons.north_east_rounded,
              label: 'Expenses',
              count: 18,
            ),
            ModuleTab(
              icon: Icons.south_west_rounded,
              label: 'Income',
              count: 1,
            ),
            ModuleTab(icon: Icons.pie_chart_rounded, label: 'Reports'),
          ],
        ),
      ),
    );
    expect(find.text('18'), findsOneWidget);
    await tester.tap(find.text('Reports'));
    await tester.pumpAndSettle();
    expect(controller.index, 2);
  });

  testWidgets('a split row shows its +N badge and signed amount', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(
        TransactionRow(
          transaction: _tx(
            1,
            DateTime(2026, 11, 12),
            49.35,
            note: 'Kana Ram Vegetarian Noon Foods',
            splits: [
              CategorySplit()
                ..categoryId = 1
                ..amount = 30,
              CategorySplit()
                ..categoryId = 2
                ..amount = 19.35,
            ],
          ),
          categoryName: 'Food & Dining',
          categoryIcon: Icons.restaurant,
          categoryColor: Colors.red,
          background: colors.card,
          accountName: 'ENBD Card',
          onTap: () {},
        ),
      ),
    );
    expect(find.text('+1'), findsOneWidget);
    expect(find.text('−'), findsOneWidget);
    expect(find.text('Kana Ram Vegetarian Noon Foods'), findsOneWidget);
  });

  testWidgets('money parts fit on small phones with large text', (
    tester,
  ) async {
    final month = DateTime(2026, 11);
    final txs = [
      for (var i = 0; i < 6; i++)
        _tx(
          i,
          DateTime(2026, 11, 14 - i),
          98765.43,
          categoryId: i % 3 + 1,
          note: 'A long note about where this money went today',
        ),
    ];
    for (final width in [320.0, 360.0]) {
      for (final scale in [1.0, 1.3]) {
        await tester.pumpWidget(
          _host(
            Column(
              children: [
                MoneyListHero(
                  type: TransactionType.expense,
                  transactions: txs,
                  month: month,
                  currencyCode: 'AED',
                  categoryNames: const {
                    1: 'Children education and school fees',
                    2: 'Food & Dining',
                    3: 'Transport',
                  },
                  colorFor: (_) => Colors.teal,
                  colors: colors,
                ),
                TransactionDayCard(
                  day: DateTime(2026, 11, 14),
                  transactions: txs.take(2).toList(),
                  colors: colors,
                  rowBuilder: (t) => TransactionRow(
                    transaction: t,
                    categoryName: 'Children education and school fees',
                    categoryIcon: Icons.school,
                    categoryColor: Colors.indigo,
                    background: colors.card,
                    accountName: 'Emirates NBD Platinum Credit Card',
                    showCurrencyCode: true,
                    onTap: () {},
                  ),
                ),
                PendingMoneyCard(
                  pending: [txs.first..isPending = true],
                  onConfirm: (_) {},
                  colors: colors,
                ),
                RecurringPreviewCard(
                  title: 'Children school fees second term',
                  amount: 98765.43,
                  currency: 'AED',
                  type: TransactionType.expense,
                  frequency: RecurringFrequency.quarterly,
                  startDate: month,
                  categoryName: 'Education',
                  categoryIcon: Icons.school,
                  categoryColor: Colors.indigo,
                  colors: colors,
                ),
              ],
            ),
            width: width,
            textScale: scale,
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: '$width @ $scale');
      }
    }
  });
}
