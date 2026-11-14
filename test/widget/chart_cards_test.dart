import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lifeflow/app/theme/lifeflow_theme.dart';
import 'package:lifeflow/core/widgets/card_kit.dart';
import 'package:lifeflow/features/money/widgets/financial_trend_line_chart.dart';
import 'package:lifeflow/features/money/widgets/monthly_comparison_bar_chart.dart';
import 'package:lifeflow/services/currency_service.dart';

import 'helpers/test_helpers.dart';

/// One month with AED and USD money, personal and business mixed.
MonthlyComparisonData _month(DateTime m) => MonthlyComparisonData(
  month: m,
  income: 11000, // 10000 AED + 1000 USD — never meaningful as one number
  expense: 6500,
  personalIncome: 9000,
  personalExpense: 5500,
  businessIncome: 2000,
  businessExpense: 1000,
  incomeByCode: const {'AED': 10000, 'USD': 1000},
  expenseByCode: const {'AED': 6000, 'USD': 500},
  personalIncomeByCode: const {'AED': 8000, 'USD': 1000},
  personalExpenseByCode: const {'AED': 5000, 'USD': 500},
);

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
  final months = [
    for (var i = 0; i < 12; i++) _month(DateTime(2026, i + 1, 1)),
  ];
  final selected = DateTime(2026, 11, 1);

  group('MonthlyComparisonData.totals', () {
    final d = _month(DateTime(2026, 11, 1));

    test('one currency at a time, never mixed', () {
      expect(d.totals(currency: 'AED'), (income: 10000.0, expense: 6000.0));
      expect(d.totals(currency: 'USD'), (income: 1000.0, expense: 500.0));
      expect(d.totals(currency: 'EUR'), (income: 0.0, expense: 0.0));
    });

    test('personal and business split per currency', () {
      expect(d.totals(currency: 'AED', scope: 'Personal'), (
        income: 8000.0,
        expense: 5000.0,
      ));
      expect(d.totals(currency: 'AED', scope: 'Business'), (
        income: 2000.0,
        expense: 1000.0,
      ));
    });

    test('falls back to overall totals without per-currency data', () {
      final old = MonthlyComparisonData(
        month: DateTime(2026, 1, 1),
        income: 100,
        expense: 40,
        personalIncome: 70,
        personalExpense: 30,
        businessIncome: 30,
        businessExpense: 10,
      );
      expect(old.totals(currency: 'AED'), (income: 100.0, expense: 40.0));
      expect(old.totals(currency: 'AED', scope: 'Business'), (
        income: 30.0,
        expense: 10.0,
      ));
    });
  });

  test('charts start on the default currency, else the first with data', () {
    final def = CurrencyService.instance.code;
    expect(initialChartCurrency(null), def);
    expect(initialChartCurrency([def, 'ZZZ']), def);
    expect(initialChartCurrency(['ZZZ', 'YYY']), 'ZZZ');
    expect(sortedChartCurrencies(['ZZZ', def, 'AAA']).first, def);
  });

  testWidgets('comparison legend hides a series but never both', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(
        EnhancedMonthlyComparisonChart(
          allData: months,
          selectedMonth: selected,
          availableCurrencies: const ['AED', 'USD'],
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Net'), findsOneWidget);

    await tester.tap(find.widgetWithText(LegendToggle, 'Income'));
    await tester.pumpAndSettle();
    expect(find.text('Net'), findsNothing, reason: 'only expense shown');

    await tester.tap(find.widgetWithText(LegendToggle, 'Expense'));
    await tester.pumpAndSettle();
    final income = tester.widget<LegendToggle>(
      find.widgetWithText(LegendToggle, 'Income'),
    );
    expect(income.on, isTrue, reason: 'hiding the last one shows the other');
  });

  testWidgets('both chart cards fit on small phones with large text', (
    tester,
  ) async {
    for (final width in [320.0, 360.0]) {
      for (final scale in [1.0, 1.3]) {
        await tester.pumpWidget(
          _host(
            Column(
              children: [
                EnhancedMonthlyComparisonChart(
                  key: ValueKey('c$width$scale'),
                  allData: months,
                  selectedMonth: selected,
                  availableCurrencies: const ['AED', 'USD'],
                ),
                FinancialTrendLineChart(
                  key: ValueKey('t$width$scale'),
                  allData: months,
                  selectedMonth: selected,
                  availableCurrencies: const ['AED', 'USD'],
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
