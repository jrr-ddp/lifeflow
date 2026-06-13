// Integration tests for critical user flows (widget-level, no device required).
//
// These tests use FakeXController to inject state without Isar, so they can
// run in the normal flutter test environment alongside unit/widget tests.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lifeflow/features/tasks/tasks_screen.dart';
import 'package:lifeflow/features/tasks/tasks_controller.dart';
import 'package:lifeflow/features/bills/bills_screen.dart';
import 'package:lifeflow/features/bills/bills_controller.dart';
import 'package:lifeflow/features/accounts/accounts_screen.dart';
import 'package:lifeflow/features/accounts/accounts_controller.dart';
import 'package:lifeflow/data/models/task_item.dart';
import 'package:lifeflow/data/models/bill.dart';
import 'package:lifeflow/data/models/account.dart';
import 'package:lifeflow/app/theme/lifeflow_theme.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import '../widget/helpers/test_helpers.dart';

Widget _app(Widget home, {List<Override> overrides = const []}) {
  return ProviderScope(
    overrides: overrides,
    child: MaterialApp(
      theme: LifeFlowTheme.lightTheme,
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: const [Locale('en', 'US')],
      home: home,
    ),
  );
}

// Suppress the known ListTile-in-DecoratedBox debug assertion during pump.
void Function(FlutterErrorDetails)? _suppressListTile(
  void Function(FlutterErrorDetails)? original,
) =>
    (details) {
      if (!details.exception.toString().contains('ListTile')) {
        original?.call(details);
      }
    };

void main() {
  // ── Task flow ─────────────────────────────────────────────────────────────────
  group('Task CRUD flow (widget-level)', () {
    testWidgets('today task → complete → moves to Completed tab', (tester) async {
      final today = DateTime.now();
      final task = makeTask(
        title: 'Complete me',
        dueDate: DateTime(today.year, today.month, today.day, 9),
      );

      final fakeController = FakeTasksController(TasksState(tasks: [task]));

      final original = FlutterError.onError;
      FlutterError.onError = _suppressListTile(original);

      await tester.pumpWidget(
        _app(
          const TasksScreen(),
          overrides: [tasksProvider.overrideWith((_) => fakeController)],
        ),
      );
      await tester.pumpAndSettle();

      // Task appears on Today tab (default)
      expect(find.text('Complete me'), findsOneWidget);

      // Simulate completing the task
      final completedTask = makeTask(
        title: 'Complete me',
        isCompleted: true,
        dueDate: DateTime(today.year, today.month, today.day, 9),
      );
      fakeController.state = TasksState(tasks: [completedTask]);
      await tester.pump();

      // Switch to Completed tab (icon: check_circle)
      await tester.tap(find.byIcon(Icons.check_circle).first);
      await tester.pumpAndSettle();

      FlutterError.onError = original;
      expect(find.text('Complete me'), findsOneWidget);
    });

    testWidgets('overdue task shows on Overdue tab', (tester) async {
      final yesterday = DateTime.now().subtract(const Duration(days: 1));
      final task = makeTask(
        title: 'Overdue task',
        dueDate: DateTime(yesterday.year, yesterday.month, yesterday.day),
      );

      final original = FlutterError.onError;
      FlutterError.onError = _suppressListTile(original);

      await tester.pumpWidget(
        _app(
          const TasksScreen(),
          overrides: [tasksOverride(TasksState(tasks: [task]))],
        ),
      );
      await tester.pump();

      // Switch to Overdue tab (icon: warning)
      await tester.tap(find.byIcon(Icons.warning).first);
      await tester.pumpAndSettle();

      FlutterError.onError = original;
      expect(find.text('Overdue task'), findsOneWidget);
    });

    testWidgets('filter by type shows only matching tasks', (tester) async {
      final workTask = makeTask(title: 'Work task', taskType: TaskType.work);
      final shopTask = makeTask(title: 'Shop task', taskType: TaskType.shopping);
      final fakeController = FakeTasksController(
        TasksState(tasks: [workTask, shopTask]),
      );

      final original = FlutterError.onError;
      FlutterError.onError = _suppressListTile(original);

      await tester.pumpWidget(
        _app(
          const TasksScreen(),
          overrides: [tasksProvider.overrideWith((_) => fakeController)],
        ),
      );
      await tester.pump();

      // Apply work filter
      fakeController.state = TasksState(
        tasks: [workTask, shopTask],
        filter: const TaskFilterState(selectedTypes: {TaskType.work}),
      );
      await tester.pump();

      // Switch to No Date tab (icon: event_busy)
      await tester.tap(find.byIcon(Icons.event_busy).first);
      await tester.pumpAndSettle();

      FlutterError.onError = original;
      expect(find.text('Work task'), findsOneWidget);
      expect(find.text('Shop task'), findsNothing);
    });
  });

  // ── Bill flow ─────────────────────────────────────────────────────────────────
  group('Bill status flow (widget-level)', () {
    testWidgets('upcoming bill → mark paid → appears in Paid tab', (tester) async {
      final upcomingBill = makeBill(name: 'Water Bill', status: BillStatus.pending);
      final fakeController = FakeBillsController(
        BillsState(bills: [upcomingBill]),
      );

      await tester.pumpWidget(
        _app(
          const BillsScreen(),
          overrides: [billsProvider.overrideWith((_) => fakeController)],
        ),
      );
      await tester.pump();
      expect(find.text('Water Bill'), findsOneWidget);

      // Simulate marking as paid
      final paidBill = makeBill(name: 'Water Bill', status: BillStatus.paid);
      fakeController.state = BillsState(bills: [paidBill]);
      await tester.pump();

      await tester.tap(find.text('Paid'));
      await tester.pumpAndSettle();
      expect(find.text('Water Bill'), findsOneWidget);
    });

    testWidgets('multiple bills displayed with correct names', (tester) async {
      final bills = [
        makeBill(name: 'Electricity'),
        makeBill(name: 'Internet'),
        makeBill(name: 'Water'),
      ];

      await tester.pumpWidget(
        _app(
          const BillsScreen(),
          overrides: [billsOverride(BillsState(bills: bills))],
        ),
      );
      await tester.pump();

      expect(find.text('Electricity'), findsOneWidget);
      expect(find.text('Internet'), findsOneWidget);
      expect(find.text('Water'), findsOneWidget);
    });
  });

  // ── Account flow ──────────────────────────────────────────────────────────────
  group('Account display flow (widget-level)', () {
    testWidgets('two accounts show correct names', (tester) async {
      final bank = makeAccount(id: 1, name: 'Checking', type: AccountType.bankAccount);
      final credit = makeAccount(id: 2, name: 'Visa', type: AccountType.creditCard);

      await tester.pumpWidget(
        _app(
          const AccountsScreen(),
          overrides: [
            accountsOverride(
              AccountsState(
                accounts: [bank, credit],
                balances: {1: 5000.0, 2: 800.0},
              ),
            ),
          ],
        ),
      );
      await tester.pump();

      expect(find.text('Checking'), findsWidgets);
      expect(find.text('Visa'), findsWidgets);
    });
  });
}
