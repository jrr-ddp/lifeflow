import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lifeflow/features/tasks/tasks_controller.dart';
import 'package:lifeflow/features/tasks/manage_recurring_tasks_controller.dart';
import 'package:lifeflow/features/dashboard/dashboard_conroller.dart';
import 'package:lifeflow/features/money/money_controller.dart';
import 'package:lifeflow/features/bills/bills_controller.dart';
import 'package:lifeflow/features/accounts/accounts_controller.dart';
import 'package:lifeflow/features/services/services_controller.dart';
import 'package:lifeflow/features/recurring/recurring_controller.dart';
import 'package:lifeflow/providers/premium_status_provider.dart';
import 'package:lifeflow/data/models/task_item.dart';
import 'package:lifeflow/data/models/transaction.dart';
import 'package:lifeflow/data/models/bill.dart';
import 'package:lifeflow/data/models/account.dart';
import 'package:lifeflow/data/models/asset.dart';
import 'package:lifeflow/data/models/service_record.dart';
import 'package:lifeflow/data/models/recurring_transaction.dart';
import 'package:lifeflow/app/theme/lifeflow_theme.dart';
import 'package:purchases_flutter/purchases_flutter.dart';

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
  @override
  Future<void> deleteEntireSeries(String seriesId) async {}
}

class FakeManageRecurringTasksController
    extends ManageRecurringTasksController {
  FakeManageRecurringTasksController(ManageRecurringTasksState initialState)
    : super() {
    state = initialState;
  }

  @override
  Future<void> loadData() async {}
  @override
  Future<void> togglePaused(TaskItem representative) async {}
  @override
  Future<void> deleteSeries(String seriesId) async {}
  @override
  Future<List<TaskItem>> findCleanupCandidates() async => [];
  @override
  Future<int> cleanupDuplicates() async => 0;
}

class FakeDashboardController extends DashboardController {
  FakeDashboardController(DashboardState initialState) : super() {
    state = initialState;
  }

  @override
  Future<void> loadDashboard() async {}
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
  Future<void> unarchive(int id) async {}
  @override
  Future<bool> deleteIfEmpty(int id) async => true;
}

class FakeServicesController extends ServicesController {
  FakeServicesController(ServicesState initialState) : super() {
    state = initialState;
  }

  @override
  Future<void> loadData() async {}
  @override
  Future<void> updateService(ServiceRecord service) async {}
  @override
  Future<void> deleteAsset(int id) async {}
  @override
  Future<void> deleteService(int id) async {}
}

class FakeRecurringController extends RecurringController {
  FakeRecurringController(RecurringState initialState) : super() {
    state = initialState;
  }

  @override
  Future<void> loadData() async {}
  @override
  Future<void> toggleActive(int id) async {}
  @override
  Future<void> deleteRecurring(int id) async {}
  @override
  Future<int> generateDueTransactions() async => 0;
}

class FakePremiumStatusNotifier extends PremiumStatusNotifier {
  final PremiumStatus _status;
  FakePremiumStatusNotifier(this._status);

  @override
  Future<PremiumStatus> build() async => _status;

  @override
  Future<void> refresh({
    CustomerInfo? customerInfo,
    bool forceRefresh = false,
  }) async {}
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

Override manageRecurringTasksOverride(ManageRecurringTasksState state) =>
    manageRecurringTasksProvider.overrideWith(
      (_) => FakeManageRecurringTasksController(state),
    );

Override dashboardOverride(DashboardState state) =>
    dashboardProvider.overrideWith((_) => FakeDashboardController(state));

Override servicesOverride(ServicesState state) =>
    servicesProvider.overrideWith((_) => FakeServicesController(state));

Override recurringOverride(RecurringState state) =>
    recurringProvider.overrideWith((_) => FakeRecurringController(state));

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

/// Like [testApp], but also registers a `/upgrade` named route — several
/// screens do a `Navigator.pushNamed(context, '/upgrade')` for free users
/// (CategoriesScreen._addCategory, AccountsScreen._openTransfer, Settings'
/// _requiresPremium) and plain [testApp]'s MaterialApp doesn't define any
/// named routes.
Widget testAppWithUpgradeRoute(
  Widget child, {
  List<Override> overrides = const [],
}) {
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
      routes: {'/upgrade': (_) => const Scaffold(body: Text('Upgrade Screen'))},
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
  bool isSeriesPaused = false,
  RecurrenceType recurrenceType = RecurrenceType.weekly,
  int recurrenceInterval = 1,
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
    ..isSeriesPaused = isSeriesPaused
    ..recurrenceType = recurrenceType
    ..recurrenceInterval = recurrenceInterval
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

Asset makeAsset({
  int id = 1,
  String name = 'My Car',
  AssetGroup group = AssetGroup.vehicle,
}) {
  return Asset()
    ..id = id
    ..uid = 'uid-asset-$id'
    ..name = name
    ..group = group
    ..createdAt = DateTime.now()
    ..updatedAt = DateTime.now();
}

ServiceRecord makeService({
  int id = 1,
  int assetId = 1,
  String serviceType = 'Oil Change',
  DateTime? lastServiceDate,
  DateTime? nextDueDate,
  int intervalDays = 0,
  double? cost,
  String? currency,
  String? notes,
}) {
  return ServiceRecord()
    ..id = id
    ..uid = 'uid-service-$id'
    ..assetId = assetId
    ..serviceType = serviceType
    ..lastServiceDate = lastServiceDate ?? DateTime.now()
    ..intervalDays = intervalDays
    ..nextDueDate = nextDueDate
    ..cost = cost
    ..currency = currency
    ..notes = notes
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

RecurringTransaction makeRecurring({
  int id = 1,
  String title = 'Monthly Salary',
  double amount = 5000,
  String currency = 'AED',
  TransactionType type = TransactionType.income,
  TransactionScope scope = TransactionScope.personal,
  RecurringFrequency frequency = RecurringFrequency.monthly,
  bool isActive = true,
  bool requiresConfirmation = false,
  DateTime? nextDueDate,
}) {
  final now = DateTime.now();
  return RecurringTransaction()
    ..id = id
    ..uid = 'uid-$id'
    ..title = title
    ..amount = amount
    ..currency = currency
    ..categoryId = 1
    ..type = type
    ..scope = scope
    ..frequency = frequency
    ..startDate = DateTime(2025, 1, 1)
    ..nextDueDate = nextDueDate ?? now.add(const Duration(days: 5))
    ..isActive = isActive
    ..requiresConfirmation = requiresConfirmation
    ..createdAt = now
    ..updatedAt = now;
}

/// The test font draws every glyph as a full square, which makes text far
/// wider than on a phone. Where a real system font is available (Segoe UI
/// on Windows, close to Inter in width), load it under the app's font
/// family so widths are realistic.
Future<void> loadRealisticFont() async {
  const candidates = [
    'C:/Windows/Fonts/segoeui.ttf',
    'C:/Windows/Fonts/segoeuib.ttf',
  ];
  final files = candidates.map(File.new).where((f) => f.existsSync()).toList();
  if (files.isEmpty) return;
  // 'Inter_regular' is the family name GoogleFonts.inter() gives the theme.
  for (final family in ['Inter_regular', 'Roboto']) {
    final loader = FontLoader(family);
    for (final f in files) {
      loader.addFont(Future.value(ByteData.sublistView(f.readAsBytesSync())));
    }
    await loader.load();
  }
}
