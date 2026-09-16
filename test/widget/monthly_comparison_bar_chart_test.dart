// Regression coverage for commit 6fcc90b ("fix(dashboard): stop red-screen
// crash navigating monthly comparison chart past 2024-2026").
//
// The bug: `_EnhancedMonthlyComparisonChartState.availableYears` was
// computed once in `initState` as
// `{...fromData, DateTime.now().year, now-1, now-2}` and then only ever
// updated inside `didUpdateWidget` for `selectedYear` — `availableYears`
// itself was never recomputed there. So paging the dashboard's month header
// to any year outside that frozen 3-year window (older than `now - 2`, or
// newer than `now`) left `selectedYear` pointing at a value no longer
// present in the year filter chip's `DropdownButton.items`, which trips
// Flutter's "exactly one item's value must match the button's value"
// assertion — the red screen.
//
// The fix recomputes `availableYears` (now also including
// `widget.selectedMonth.year`) every time `didUpdateWidget` sees a new
// `selectedMonth`, so the dropdown's value is always present in its items.
//
// These tests drive the widget the same way DashboardScreen does: it is
// rebuilt in place with a new `selectedMonth` (via
// `_buildMonthHeader`'s prev/next-month buttons and the month picker),
// which is exactly what triggers `didUpdateWidget` rather than recreating
// State — so re-pumping the same widget type with a new `selectedMonth`
// prop is the faithful way to reproduce the crash path.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lifeflow/features/money/widgets/monthly_comparison_bar_chart.dart';

MonthlyComparisonData _data(
  DateTime month, {
  double income = 1000,
  double expense = 500,
}) {
  return MonthlyComparisonData(
    month: month,
    income: income,
    expense: expense,
    personalIncome: income,
    personalExpense: expense,
    businessIncome: 0,
    businessExpense: 0,
  );
}

Widget _wrap(Widget child) => MaterialApp(home: Scaffold(body: child));

void main() {
  group('EnhancedMonthlyComparisonChart year-boundary navigation (6fcc90b)', () {
    testWidgets('builds for an initial month inside the default 3-year window', (
      tester,
    ) async {
      await tester.pumpWidget(
        _wrap(
          EnhancedMonthlyComparisonChart(
            allData: [_data(DateTime(2026, 6, 1))],
            selectedMonth: DateTime(2026, 6, 1),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.byType(EnhancedMonthlyComparisonChart), findsOneWidget);
      expect(find.text('2026'), findsOneWidget);
    });

    testWidgets(
      'does not crash paging forward past the frozen window (2026 -> 2027)',
      (tester) async {
        final data = [_data(DateTime(2026, 6, 1)), _data(DateTime(2027, 6, 1))];

        await tester.pumpWidget(
          _wrap(
            EnhancedMonthlyComparisonChart(
              allData: data,
              selectedMonth: DateTime(2026, 6, 1),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);

        // Rebuild in place with a new selectedMonth — same code path as
        // DashboardScreen's "Next Month" button driving the chart via
        // didUpdateWidget, not a fresh State.
        await tester.pumpWidget(
          _wrap(
            EnhancedMonthlyComparisonChart(
              allData: data,
              selectedMonth: DateTime(2027, 6, 1),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(find.text('2027'), findsOneWidget);
      },
    );

    testWidgets(
      'does not crash paging backward past the frozen window (2026 -> 2022)',
      (tester) async {
        final data = [_data(DateTime(2026, 6, 1)), _data(DateTime(2022, 6, 1))];

        await tester.pumpWidget(
          _wrap(
            EnhancedMonthlyComparisonChart(
              allData: data,
              selectedMonth: DateTime(2026, 6, 1),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);

        await tester.pumpWidget(
          _wrap(
            EnhancedMonthlyComparisonChart(
              allData: data,
              selectedMonth: DateTime(2022, 6, 1),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(find.text('2022'), findsOneWidget);
      },
    );

    testWidgets(
      'does not crash stepping month-by-month across the 2024/2025/2026 '
      'boundary in both directions',
      (tester) async {
        final years = [2026, 2025, 2024, 2023, 2024, 2025, 2026, 2027, 2026];
        final allData = [for (final y in years.toSet()) _data(DateTime(y, 6, 1))];

        Widget build(int year) => _wrap(
          EnhancedMonthlyComparisonChart(
            allData: allData,
            selectedMonth: DateTime(year, 6, 1),
          ),
        );

        await tester.pumpWidget(build(years.first));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);

        for (final year in years.skip(1)) {
          await tester.pumpWidget(build(year));
          await tester.pumpAndSettle();
          expect(
            tester.takeException(),
            isNull,
            reason: 'chart crashed navigating to year $year',
          );
          expect(
            find.text(year.toString()),
            findsOneWidget,
            reason: 'year chip did not show $year after navigating to it',
          );
        }
      },
    );

    testWidgets(
      'does not crash when the same out-of-window year is selected via the '
      'month picker without an intermediate step (direct jump)',
      (tester) async {
        final data = [_data(DateTime(2026, 1, 1))];

        await tester.pumpWidget(
          _wrap(
            EnhancedMonthlyComparisonChart(
              allData: data,
              selectedMonth: DateTime(2026, 1, 1),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // A direct jump several years back, as `_showMonthPicker` allows.
        await tester.pumpWidget(
          _wrap(
            EnhancedMonthlyComparisonChart(
              allData: data,
              selectedMonth: DateTime(2019, 1, 1),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(find.text('2019'), findsOneWidget);
      },
    );
  });
}
