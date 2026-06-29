import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lifeflow/features/tasks/tasks_controller.dart';
import 'package:lifeflow/features/money/money_controller.dart';
import 'package:lifeflow/features/bills/bills_controller.dart';
import 'package:lifeflow/features/accounts/accounts_controller.dart';
import 'package:lifeflow/providers/premium_status_provider.dart';
import 'package:lifeflow/data/models/task_item.dart';
import 'package:lifeflow/data/models/transaction.dart';
import 'package:lifeflow/data/models/bill.dart';
import 'package:lifeflow/data/models/account.dart';
import 'package:lifeflow/app/theme/lifeflow_theme.dart';

// ── Fake Controllers (extend real controllers — no DB calls) ───────────────────
// Extending the real type satisfies StateNotifierProvider<T, S>.overrideWith().

class FakeTasksController extends TasksController {
  FakeTasksController(TasksState initialState) : super() {
    state = initialState;
  }

  @override
  Future<void> loadData() async {}
  @override
  Future<void> toggleComplete(int id) async {}
  @override
  Future<void> deleteTask(int id) async {}
  @override
  Future<void> skipTask(int id) async {}
  @override
  Future<void> rescheduleTask(int id, DateTime newDate) async {}
  @override
  Future<void> deleteThisOnlyRecurring(int id) async {}
  @override
  Future<void> deleteThisAndFuture(int id) async {}
  @override
  Future<void> updateThisAndFuture(TaskItem task) async {}
}

class FakeMoneyController extends MoneyController {
  FakeMoneyController(MoneyState initialState) : super() {
    state = initialState;
  }

  @override
  Future<void> loadData() async {}
  @override
  void changeMonth(DateTime month) {
    state = state.copyWith(selectedMonth: month);
  }
  @override
  Future<void> deleteTransaction(int id) async {}
}

class FakeBillsController extends BillsController {
  FakeBillsController(BillsState initialState) : super() {
    state = initialState;
  }

  @override
  Future<void> loadData() async {}
  @override
  Future<void> markAsPaid(int id) async {}
  @override
  Future<void> markAsUnpaid(int id) async {}
  @override
  Future<void> deleteBill(int id) async {}
}

class FakeAccountsController extends AccountsController {
  FakeAccountsController(AccountsState initialState) : super() {
    state = initialState;
  }

  @override
  Future<void> loadData() async {}
  @override
  Future<void> archive(int id) async {}
  @override
  Future<bool> deleteIfEmpty(int id) async => true;
}

class FakePremiumStatusNotifier extends PremiumStatusNotifier {
  final PremiumStatus _status;
  FakePremiumStatusNotifier(this._status);

  @override
  Future<PremiumStatus> build() async => _status;

  @override
  Future<void> refresh() async {}
}

// ── Provider overrides ────────────────────────────────────────────────────────

Override tasksOverride(TasksState state) =>
    tasksProvider.overrideWith((_) => FakeTasksController(state));

Override moneyOverride(MoneyState state) =>
    moneyProvider.overrideWith((_) => FakeMoneyController(state));

Override billsOverride(BillsState state) =>
    billsProvider.overrideWith((_) => FakeBillsController(state));

Override accountsOverride(AccountsState state) =>
    accountsProvider.overrideWith((_) => FakeAccountsController(state));

Override premiumOverride(PremiumStatus status) =>
    premiumStatusProvider.overrideWith(() => FakePremiumStatusNotifier(status));

// ── Wrapped widget builder ────────────────────────────────────────────────────

/// Wraps a widget with the minimal MaterialApp + ProviderScope needed for tests.
Widget testApp(Widget child, {List<Override> overrides = const []}) {
  return ProviderScope(
    overrides: overrides,
    child: MaterialApp(
      theme: LifeFlowTheme.lightTheme,
      darkTheme: LifeFlowTheme.darkTheme,
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: const [Locale('en', 'US')],
      home: child,
    ),
  );
}

// ── Factory helpers ────────────────────────────────────────────────────────────

TaskItem makeTask({
  bool isCompleted = false,
  TaskPriority priority = TaskPriority.medium,
  TaskType taskType = TaskType.personal,
  String title = 'Test Task',
  DateTime? dueDate,
  DateTime? completedAt,
  bool isRecurring = false,
  String? seriesId,
}) {
  final now = DateTime.now();
  return TaskItem()
    ..uid = 'uid-${now.microsecondsSinceEpoch}'
    ..title = title
    ..isCompleted = isCompleted
    ..completedAt = completedAt ?? (isCompleted ? now : null)
    ..priority = priority
    ..taskType = taskType
    ..dueDate = dueDate
    ..isRecurring = isRecurring
    ..seriesId = seriesId
    ..createdAt = now
    ..updatedAt = now;
}

Transaction makeTx({
  TransactionType type = TransactionType.expense,
  double amount = 150,
  String currency = 'AED',
  DateTime? date,
}) {
  return Transaction()
    ..uid = 'uid-${DateTime.now().microsecondsSinceEpoch}'
    ..type = type
    ..amount = amount
    ..currency = currency
    ..date = date ?? DateTime(2025, 6, 15)
    ..scope = TransactionScope.personal
    ..categoryId = 1
    ..isPending = false
    ..createdAt = DateTime.now()
    ..updatedAt = DateTime.now();
}

Bill makeBill({
  BillStatus status = BillStatus.pending,
  String name = 'Internet Bill',
  double amount = 100,
}) {
  final due = DateTime.now().add(const Duration(days: 5));
  return Bill()
    ..uid = 'uid-${DateTime.now().microsecondsSinceEpoch}'
    ..name = name
    ..amount = amount
    ..currency = 'AED'
    ..categoryId = 1
    ..dueDate = due
    ..nextDueDate = due
    ..recurrence = BillRecurrence.monthly
    ..status = status
    ..createdAt = DateTime.now()
    ..updatedAt = DateTime.now();
}

Account makeAccount({
  int id = 1,
  AccountType type = AccountType.bankAccount,
  String name = 'Main Account',
  String currency = 'AED',
}) {
  return Account()
    ..id = id
    ..uid = 'uid-$id'
    ..name = name
    ..type = type
    ..currency = currency
    ..initialBalance = 0
    ..createdAt = DateTime.now()
    ..updatedAt = DateTime.now();
}
