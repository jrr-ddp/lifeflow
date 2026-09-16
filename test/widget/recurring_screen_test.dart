import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:lifeflow/features/recurring/recurring_screen.dart';
import 'package:lifeflow/features/recurring/recurring_controller.dart';
import 'package:lifeflow/data/models/transaction.dart';
import 'package:lifeflow/providers/premium_status_provider.dart';
import 'helpers/test_helpers.dart';

// NOTE ON SCOPE: The task brief that led to this file expected RecurringScreen
// to show a "pending confirmation" banner (confirm / skip-remind-later /
// dismiss) matching the help manual's "What is 'Requires Confirmation'?" entry.
// Having read recurring_screen.dart in full, no such banner exists here: that
// flow (confirmPendingTransaction / recordNow) lives entirely in
// lib/features/money/money_controller.dart + confirm_transaction_sheet.dart,
// surfaced on the Money tab — which matches what the help text itself says
// ("Open the Money tab — you'll see a yellow 'Awaiting Confirmation' banner").
// RecurringScreen only shows the Active/Inactive list with a pause/resume
// switch per item, so that's what these tests cover instead.
//
// NOTE ON THE ZONE GUARD BELOW: RecurringScreen.initState() calls
// `_loadCategories()`, an unguarded `async` method that does
// `await CategoryRepository().getAll()` with no try/catch. CategoryRepository
// reaches straight into `IsarService.db`, which throws a synchronous
// StateError ("Isar has not been opened") whenever Isar hasn't been opened —
// which, in this project's widget tests, it never is (see
// test/unit/recurring_transaction_repository_test.dart's own comment: "…doesn't
// touch Isar, so it's safe to call directly" — there's no Isar test harness in
// this codebase). In the real app this never fires because main.dart opens
// Isar before any screen mounts; it only shows up here because the screen is
// being pumped in isolation. The widget's build() doesn't depend on that
// Future ever completing (categories just fall back to an empty cache), so the
// rendered tree is unaffected — but left unguarded, Dart reports the orphaned
// Future's rejection as an uncaught zone error, which flutter_test attaches to
// the enclosing pumpWidget/pump call and fails the test even though nothing
// actually went wrong on screen. `_pumpRecurringScreen` below runs the pump
// inside its own zone so it can recognize and swallow *only* that one expected
// error, while letting any other exception fail the test normally.
//
// FINDING (reported, not fixed): AddRecurringScreen's own `_loadCategories()`
// has the same unguarded-repository-call shape (its `_loadAccounts()`
// neighbour, a few lines away, wraps its repo call in try/catch — this one
// doesn't), and RecurringScreen/AddRecurringScreen construct
// CategoryRepository()/AccountRepository() directly rather than receiving them
// injectably, unlike the controllers reached through provider overrides. That
// combination is what makes this widget untestable through the project's
// normal Fake-controller pattern without the workaround below.
Future<void> _pumpRecurringScreen(
  WidgetTester tester, {
  required RecurringState state,
}) async {
  final completer = Completer<void>();
  runZonedGuarded(
    () async {
      await tester.pumpWidget(
        testApp(
          const RecurringScreen(),
          overrides: [
            recurringOverride(state),
            premiumOverride(const PremiumStatus.free()),
          ],
        ),
      );
      await tester.pump();
      if (!completer.isCompleted) completer.complete();
    },
    (error, stack) {
      final isExpectedIsarError =
          error is StateError &&
          error.toString().contains('Isar has not been opened');
      if (isExpectedIsarError) return;
      if (!completer.isCompleted) completer.completeError(error, stack);
    },
  );
  await completer.future;
}

void main() {
  setUp(() {
    // RecurringScreen's initState reads SharedPreferences (first-visit help
    // tooltip) via a post-frame callback, and pops a "Auto Transactions" help
    // dialog the first time the screen is seen. Mark it as already-shown so
    // it doesn't cover the screen (and duplicate "Auto Transactions" text)
    // during these tests.
    SharedPreferences.setMockInitialValues({'recurring_help_shown': true});
  });

  group('RecurringScreen', () {
    testWidgets('renders without crashing', (tester) async {
      await _pumpRecurringScreen(tester, state: RecurringState());
      expect(find.byType(RecurringScreen), findsOneWidget);
    });

    testWidgets('shows "Recurring Transactions" in app bar', (tester) async {
      await _pumpRecurringScreen(tester, state: RecurringState());
      expect(find.text('Recurring Transactions'), findsOneWidget);
    });

    testWidgets('shows Active and Inactive tabs', (tester) async {
      await _pumpRecurringScreen(tester, state: RecurringState());
      expect(find.text('Active'), findsOneWidget);
      expect(find.text('Inactive'), findsOneWidget);
    });

    testWidgets('shows the empty state when there is nothing recurring', (
      tester,
    ) async {
      await _pumpRecurringScreen(tester, state: RecurringState());
      expect(find.text('Auto Transactions'), findsOneWidget);
    });

    testWidgets('shows loading indicator when isLoading', (tester) async {
      await _pumpRecurringScreen(
        tester,
        state: RecurringState(isLoading: true),
      );
      expect(find.byType(CircularProgressIndicator), findsWidgets);
    });

    testWidgets('shows an active recurring transaction title on the Active tab', (
      tester,
    ) async {
      final salary = makeRecurring(id: 1, title: 'Monthly Salary', isActive: true);
      await _pumpRecurringScreen(
        tester,
        state: RecurringState(recurring: [salary]),
      );
      expect(find.text('Monthly Salary'), findsOneWidget);
    });

    testWidgets('a paused recurring transaction is not shown on the Active tab', (
      tester,
    ) async {
      final paused = makeRecurring(id: 1, title: 'Old Subscription', isActive: false);
      await _pumpRecurringScreen(
        tester,
        state: RecurringState(recurring: [paused]),
      );
      // Active tab is selected by default and the list should be empty ->
      // empty-state copy shows instead of the paused item's title.
      expect(find.text('Old Subscription'), findsNothing);
      expect(find.text('Auto Transactions'), findsOneWidget);
    });

    testWidgets('a paused recurring transaction shows on the Inactive tab', (
      tester,
    ) async {
      final paused = makeRecurring(id: 1, title: 'Old Subscription', isActive: false);
      await _pumpRecurringScreen(
        tester,
        state: RecurringState(recurring: [paused]),
      );

      await tester.tap(find.text('Inactive'));
      await tester.pumpAndSettle();

      expect(find.text('Old Subscription'), findsOneWidget);
    });

    testWidgets('the Active switch reflects an active item as "on"', (
      tester,
    ) async {
      final active = makeRecurring(id: 1, title: 'Rent', isActive: true);
      await _pumpRecurringScreen(
        tester,
        state: RecurringState(recurring: [active]),
      );

      final switchWidget = tester.widget<Switch>(find.byType(Switch));
      expect(switchWidget.value, isTrue);
    });

    testWidgets('shows both income and expense recurring items', (
      tester,
    ) async {
      final income = makeRecurring(
        id: 1,
        title: 'Salary',
        type: TransactionType.income,
        amount: 5000,
      );
      final expense = makeRecurring(
        id: 2,
        title: 'Rent',
        type: TransactionType.expense,
        amount: 2000,
        nextDueDate: DateTime.now().add(const Duration(days: 10)),
      );
      await _pumpRecurringScreen(
        tester,
        state: RecurringState(recurring: [income, expense]),
      );

      expect(find.text('Salary'), findsOneWidget);
      expect(find.text('Rent'), findsOneWidget);
    });
  });
}
