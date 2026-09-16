// Tests for DashboardController.
//
// Unlike TasksController, DashboardController does NOT accept its
// repositories via constructor injection — it hardcodes
// `final _transactionRepo = TransactionRepository();` etc. as field
// initializers (see lib/features/dashboard/dashboard_conroller.dart). That
// makes the usual mocktail-repo house style (see
// test/controllers/tasks_controller_test.dart) unusable here: there is no
// seam to substitute a Mock. See the "flagged for follow-up" note in the
// PR/report this test file shipped with.
//
// What IS testable without a DB, and what matters most given the crash this
// suite guards against (commit 6fcc90b, "stop red-screen crash navigating
// monthly comparison chart past 2024-2026"): `changeMonth` synchronously
// updates `state.selectedMonth` and never throws, however far the requested
// month is from "today" or from the previously selected month — including
// jumps that cross year boundaries in either direction. The chart-local
// crash itself (a stale `availableYears` list going out of sync with
// `selectedYear`) lived in EnhancedMonthlyComparisonChart's State, not here;
// that is covered separately by
// test/widget/monthly_comparison_bar_chart_test.dart. This file instead
// locks down that the controller feeding that chart's `selectedMonth`
// prop behaves correctly across the same boundary, and that
// `loadDashboard` — which every `changeMonth` call fires off — can never
// leak an unhandled exception, even when its repositories fail (as they
// always will here, since Isar is never opened in a plain unit test: see
// IsarService.db, which throws a StateError until IsarService.open() has
// run). That failure path is exercised for real, not mocked.
import 'package:flutter_test/flutter_test.dart';
import 'package:lifeflow/features/dashboard/dashboard_conroller.dart';

void main() {
  group('DashboardController initial state', () {
    test('selectedMonth defaults to the current month, not loading, no error', () {
      final controller = DashboardController();
      final now = DateTime.now();

      expect(controller.state.selectedMonth, isNotNull);
      expect(controller.state.selectedMonth!.year, now.year);
      expect(controller.state.selectedMonth!.month, now.month);
      expect(controller.state.isLoading, isFalse);
      expect(controller.state.error, isNull);
    });
  });

  group('DashboardController.loadDashboard', () {
    test(
      'never throws, and surfaces an error + clears isLoading when the '
      'repositories are unavailable (no Isar instance in this test env)',
      () async {
        final controller = DashboardController();

        await controller.loadDashboard();

        expect(controller.state.isLoading, isFalse);
        expect(controller.state.error, isNotNull);
      },
    );

    test('sets isLoading true synchronously before the async work resolves', () {
      final controller = DashboardController();

      // Not awaited on purpose: assert the synchronous part of the method
      // (the `state = state.copyWith(isLoading: true, ...)` at the top)
      // took effect before the async repo calls have had a chance to run.
      // ignore: unawaited_futures
      controller.loadDashboard();

      expect(controller.state.isLoading, isTrue);
    });
  });

  // ── changeMonth: year-boundary navigation ───────────────────────────────
  // Regression coverage for 6fcc90b: the actual bug lived in the chart
  // widget's stale `availableYears` cache, but this locks down that the
  // controller driving `selectedMonth` — the prop whose change triggers the
  // chart's `didUpdateWidget` (and therefore the buggy recompute) — itself
  // never throws and always reflects the month it was just told to show,
  // no matter how far outside any previously "seen" window the new month
  // falls.
  group('DashboardController.changeMonth — year-boundary navigation', () {
    test('stepping forward one month at a time across 2024 -> 2025 -> 2026 '
        'never throws and always updates selectedMonth', () async {
      final controller = DashboardController();
      final months = [
        DateTime(2024, 10),
        DateTime(2024, 11),
        DateTime(2024, 12),
        DateTime(2025, 1),
        DateTime(2025, 2),
        DateTime(2025, 11),
        DateTime(2025, 12),
        DateTime(2026, 1),
        DateTime(2026, 2),
      ];

      for (final month in months) {
        expect(() => controller.changeMonth(month), returnsNormally);
        expect(controller.state.selectedMonth, month);
        // Let the fire-and-forget loadDashboard() triggered by changeMonth
        // settle before moving on, so failures there (there are none — see
        // the loadDashboard group above) can't leak into the next iteration.
        await Future<void>.delayed(Duration.zero);
      }
    });

    test('stepping backward one month at a time across 2026 -> 2025 -> 2024 '
        'never throws and always updates selectedMonth', () async {
      final controller = DashboardController();
      final months = [
        DateTime(2026, 2),
        DateTime(2026, 1),
        DateTime(2025, 12),
        DateTime(2025, 11),
        DateTime(2025, 2),
        DateTime(2025, 1),
        DateTime(2024, 12),
        DateTime(2024, 11),
      ];

      for (final month in months) {
        expect(() => controller.changeMonth(month), returnsNormally);
        expect(controller.state.selectedMonth, month);
        await Future<void>.delayed(Duration.zero);
      }
    });

    test('jumping directly across the boundary (skipping 2025 entirely) '
        'never throws in either direction', () async {
      final controller = DashboardController();

      expect(() => controller.changeMonth(DateTime(2024, 6)), returnsNormally);
      expect(controller.state.selectedMonth, DateTime(2024, 6));
      await Future<void>.delayed(Duration.zero);

      expect(() => controller.changeMonth(DateTime(2026, 6)), returnsNormally);
      expect(controller.state.selectedMonth, DateTime(2026, 6));
      await Future<void>.delayed(Duration.zero);

      expect(() => controller.changeMonth(DateTime(2024, 6)), returnsNormally);
      expect(controller.state.selectedMonth, DateTime(2024, 6));
    });

    test('rapid repeated navigation across the boundary settles with '
        'isLoading false and no thrown/unhandled errors', () async {
      final controller = DashboardController();
      final months = [
        DateTime(2023, 12),
        DateTime(2024, 12),
        DateTime(2025, 12),
        DateTime(2026, 12),
        DateTime(2027, 1),
        DateTime(2024, 1),
      ];

      for (final month in months) {
        controller.changeMonth(month);
      }

      await Future<void>.delayed(Duration.zero);

      expect(controller.state.selectedMonth, months.last);
      expect(controller.state.isLoading, isFalse);
    });
  });
}
