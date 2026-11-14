import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lifeflow/app/theme/lifeflow_theme.dart';
import 'package:lifeflow/features/dashboard/dashboard_breakdown.dart';
import 'package:lifeflow/features/dashboard/widgets/breakdown_sheet.dart';
import 'package:lifeflow/features/dashboard/widgets/currency_breakdown.dart';
import 'package:lifeflow/features/dashboard/widgets/month_switcher.dart';

import 'helpers/test_helpers.dart';

Widget _host(Widget child) => MaterialApp(
  theme: LifeFlowTheme.lightTheme,
  home: Scaffold(body: Center(child: child)),
);

void main() {
  setUpAll(loadRealisticFont);

  test('monthDistanceLabel', () {
    final now = DateTime(2026, 11, 14);
    expect(monthDistanceLabel(DateTime(2026, 11), now), 'This month');
    expect(monthDistanceLabel(DateTime(2026, 10), now), 'Last month');
    expect(monthDistanceLabel(DateTime(2026, 12), now), 'Next month');
    expect(monthDistanceLabel(DateTime(2026, 2), now), '9 months ago');
    expect(monthDistanceLabel(DateTime(2027, 2), now), 'In 3 months');
  });

  test('currencyMonths puts the default first, then the busiest', () {
    final list = currencyMonths(
      income: {'USD': 100, 'AED': 5000},
      expense: {'EUR': 900, 'USD': 50, 'AED': 3000},
      defaultCode: 'AED',
    );
    expect(list.map((c) => c.code), ['AED', 'EUR', 'USD']);
    expect(list[1].income, 0);
    expect(list[1].balance, -900);
  });

  testWidgets('month switcher moves months and picks from the sheet', (
    tester,
  ) async {
    var month = DateTime(2026, 6);
    await tester.pumpWidget(
      StatefulBuilder(
        builder: (context, setState) => _host(
          Padding(
            padding: const EdgeInsets.all(16),
            child: MonthSwitcher(
              month: month,
              colors: LifeFlowPalette.dashboardLight,
              onChanged: (m) => setState(() => month = m),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('June 2026'), findsOneWidget);

    await tester.tap(find.byTooltip('Next month'));
    await tester.pumpAndSettle();
    expect(month, DateTime(2026, 7));
    expect(find.text('July 2026'), findsOneWidget);

    await tester.tap(find.text('July 2026'));
    await tester.pumpAndSettle();
    expect(find.text('Choose a month'), findsOneWidget);
    await tester.tap(find.byTooltip('Previous year'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Mar'));
    await tester.pumpAndSettle();
    expect(month, DateTime(2025, 3));
    expect(find.text('Choose a month'), findsNothing);
  });

  testWidgets('breakdown sheet lists categories and opens one', (tester) async {
    int? opened = -1;
    await tester.pumpWidget(
      _host(
        Builder(
          builder: (context) => TextButton(
            onPressed: () => showCategoryBreakdownSheet(
              context,
              isIncome: false,
              currencyCode: 'AED',
              month: DateTime(2026, 11),
              colorFor: (_) => Colors.teal,
              onOpen: (id) => opened = id,
              rows: const [
                CategoryBreakdownRow(
                  categoryId: 3,
                  name: 'Groceries',
                  amount: 750,
                  fraction: 0.75,
                ),
                CategoryBreakdownRow(
                  categoryId: 4,
                  name: 'Fuel',
                  amount: 250,
                  fraction: 0.25,
                ),
              ],
            ),
            child: const Text('open'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    expect(find.text('Spending by category'), findsOneWidget);
    expect(find.text('75%'), findsOneWidget);
    await tester.tap(find.text('Fuel'));
    await tester.pumpAndSettle();
    expect(opened, 4);
    expect(find.text('Spending by category'), findsNothing);
  });

  testWidgets('currency sheet shows one card per currency', (tester) async {
    await tester.pumpWidget(
      _host(
        Builder(
          builder: (context) => TextButton(
            onPressed: () => showCurrencyBreakdownSheet(
              context,
              month: DateTime(2026, 11),
              defaultCode: 'AED',
              currencies: const [
                CurrencyMonth('AED', 5000, 3000),
                CurrencyMonth('EUR', 0, 900),
              ],
            ),
            child: const Text('open'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    expect(find.text('Money by currency'), findsOneWidget);
    expect(find.text('Default'), findsOneWidget);
    expect(
      find.text('Spending only — no income in EUR this month'),
      findsOneWidget,
    );
  });
}
