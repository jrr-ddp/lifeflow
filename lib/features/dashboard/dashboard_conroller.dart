import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/repositories/transaction_repository.dart';
import '../../data/repositories/bill_repository.dart';
import '../../data/repositories/task_repository.dart';
import '../../data/repositories/service_repository.dart';
import '../../data/repositories/category_repository.dart';
import '../../data/models/transaction.dart';
import '../../data/models/bill.dart';
import '../../data/models/task_item.dart';
import '../../data/models/service_record.dart';
import '../../data/models/asset.dart';

class DashboardState {
  //  Store totals per currency
  final Map<String, double> totalIncomeByCurrency;
  final Map<String, double> totalExpenseByCurrency;
  final Map<String, double> balanceByCurrency;
  final Map<String, double> expenseOnlyCurrencies; //  NEW

  /// The selected month's transactions, kept so the summary-card breakdown
  /// sheet can group them by category without another DB round-trip.
  final List<Transaction> monthTransactions;

  /// Category id -> name, for labelling the breakdown sheet rows.
  final Map<int, String> categoryNames;

  /// Category id -> its own colour (ARGB) where one is set, so the
  /// breakdown sheet colours match Reports and Manage Categories.
  final Map<int, int> categoryColorValues;

  final List<Bill> upcomingBills;
  final List<TaskItem> todayTasks;
  final List<ServiceRecord> upcomingServices;
  final Map<int, String> assetNames;

  /// Assets of the listed services, so rows can show the asset's type.
  final Map<int, Asset> assets;
  final bool isLoading;
  final String? error;
  final DateTime? selectedMonth;

  DashboardState({
    this.totalIncomeByCurrency = const {},
    this.totalExpenseByCurrency = const {},
    this.balanceByCurrency = const {},
    this.expenseOnlyCurrencies = const {}, //  NEW
    this.monthTransactions = const [],
    this.categoryNames = const {},
    this.categoryColorValues = const {},
    this.upcomingBills = const [],
    this.todayTasks = const [],
    this.upcomingServices = const [],
    this.assetNames = const {},
    this.assets = const {},
    this.isLoading = false,
    this.error,
    this.selectedMonth,
  });

  DashboardState copyWith({
    Map<String, double>? totalIncomeByCurrency,
    Map<String, double>? totalExpenseByCurrency,
    Map<String, double>? balanceByCurrency,
    Map<String, double>? expenseOnlyCurrencies, //  NEW
    List<Transaction>? monthTransactions,
    Map<int, String>? categoryNames,
    Map<int, int>? categoryColorValues,
    List<Bill>? upcomingBills,
    List<TaskItem>? todayTasks,
    List<ServiceRecord>? upcomingServices,
    Map<int, String>? assetNames,
    Map<int, Asset>? assets,
    bool? isLoading,
    String? error,
    DateTime? selectedMonth,
  }) {
    return DashboardState(
      totalIncomeByCurrency:
          totalIncomeByCurrency ?? this.totalIncomeByCurrency,
      totalExpenseByCurrency:
          totalExpenseByCurrency ?? this.totalExpenseByCurrency,
      balanceByCurrency: balanceByCurrency ?? this.balanceByCurrency,
      expenseOnlyCurrencies:
          expenseOnlyCurrencies ?? this.expenseOnlyCurrencies, //  NEW
      monthTransactions: monthTransactions ?? this.monthTransactions,
      categoryNames: categoryNames ?? this.categoryNames,
      categoryColorValues: categoryColorValues ?? this.categoryColorValues,
      upcomingBills: upcomingBills ?? this.upcomingBills,
      todayTasks: todayTasks ?? this.todayTasks,
      upcomingServices: upcomingServices ?? this.upcomingServices,
      assetNames: assetNames ?? this.assetNames,
      assets: assets ?? this.assets,
      isLoading: isLoading ?? this.isLoading,
      error: error,
      selectedMonth: selectedMonth ?? this.selectedMonth,
    );
  }
}

/// Upcoming first (today onwards, soonest first), then overdue (oldest
/// first).
int _upcomingThenOverdue(DateTime a, DateTime b, DateTime today) {
  final aLate = a.isBefore(today);
  final bLate = b.isBefore(today);
  if (aLate != bLate) return aLate ? 1 : -1;
  return a.compareTo(b);
}

/// Unpaid bills for the dashboard: due from today through the next 7 days,
/// then overdue ones.
List<Bill> dashboardBillsDue(Iterable<Bill> bills, DateTime now) {
  final today = DateTime(now.year, now.month, now.day);
  final end = DateTime(now.year, now.month, now.day + 8);
  return bills
      .where((b) => b.status != BillStatus.paid && b.nextDueDate.isBefore(end))
      .toList()
    ..sort(
      (a, b) => _upcomingThenOverdue(a.nextDueDate, b.nextDueDate, today),
    );
}

/// Repeating services for the dashboard: due from today through the next
/// 30 days, then overdue ones.
List<ServiceRecord> dashboardServicesDue(
  Iterable<ServiceRecord> services,
  DateTime now,
) {
  final today = DateTime(now.year, now.month, now.day);
  final end = DateTime(now.year, now.month, now.day + 31);
  return services
      .where((s) => s.nextDueDate != null && s.nextDueDate!.isBefore(end))
      .toList()
    ..sort(
      (a, b) => _upcomingThenOverdue(a.nextDueDate!, b.nextDueDate!, today),
    );
}

class DashboardController extends StateNotifier<DashboardState> {
  DashboardController() : super(DashboardState(selectedMonth: DateTime.now()));

  final _transactionRepo = TransactionRepository();
  final _billRepo = BillRepository();
  final _taskRepo = TaskRepository();
  final _serviceRepo = ServiceRepository();
  final _assetRepo = AssetRepository();
  final _categoryRepo = CategoryRepository();

  Future<void> loadDashboard() async {
    state = state.copyWith(isLoading: true, error: null);

    try {
      final month = state.selectedMonth ?? DateTime.now();
      final currentMonth = DateTime(month.year, month.month, 1);
      final nextMonth = DateTime(month.year, month.month + 1, 1);

      //  Get all transactions for the month
      final allTransactions = await _transactionRepo.getTransactionsInRange(
        currentMonth,
        nextMonth,
      );

      //  Category id -> name, for the summary-card breakdown sheet
      final allCategories = await _categoryRepo.getAll();
      final categoryNames = {
        for (final category in allCategories) category.id: category.name,
      };

      //  Calculate totals PER CURRENCY
      final incomeByCurrency = <String, double>{};
      final expenseByCurrency = <String, double>{};

      for (final transaction in allTransactions) {
        final currency = transaction.currency;
        final amount = transaction.amount;

        if (transaction.type == TransactionType.income) {
          incomeByCurrency[currency] =
              (incomeByCurrency[currency] ?? 0) + amount;
        } else if (transaction.type == TransactionType.expense) {
          expenseByCurrency[currency] =
              (expenseByCurrency[currency] ?? 0) + amount;
        }
      }

      //  FINAL LOGIC: Balance ONLY for currencies with INCOME
      final balanceByCurrency = <String, double>{};
      incomeByCurrency.forEach((currency, income) {
        final expense = expenseByCurrency[currency] ?? 0;
        balanceByCurrency[currency] = income - expense;
      });

      //  NEW: Expense-only currencies (for "Total Spent" section)
      final expenseOnlyCurrencies = <String, double>{};
      expenseByCurrency.forEach((currency, expense) {
        if (!incomeByCurrency.containsKey(currency)) {
          expenseOnlyCurrencies[currency] = expense;
        }
      });

      // Bills overdue or due in the next 7 days (today included).
      final now = DateTime.now();
      final upcomingBills = dashboardBillsDue(await _billRepo.getAll(), now);

      // Load today's tasks
      final allTasks = await _taskRepo.getAll();
      final today = DateTime(now.year, now.month, now.day);
      final tomorrow = today.add(const Duration(days: 1));

      final todayTasks = allTasks
          .where(
            (task) =>
                !task.isCompleted &&
                task.dueDate != null &&
                task.dueDate!.isAfter(
                  today.subtract(const Duration(seconds: 1)),
                ) &&
                task.dueDate!.isBefore(tomorrow),
          )
          .toList();

      // Services overdue or due in the next 30 days (today included).
      final upcomingServices = dashboardServicesDue(
        await _serviceRepo.getAll(),
        now,
      );

      // Preload the assets of those services
      final assetIds = upcomingServices.map((s) => s.assetId).toSet();
      final allAssets = await _assetRepo.getAll();

      final assetNameMap = <int, String>{};
      final assetMap = <int, Asset>{};
      for (final asset in allAssets) {
        if (assetIds.contains(asset.id)) {
          assetNameMap[asset.id] = asset.name;
          assetMap[asset.id] = asset;
        }
      }

      // debugPrint(' Dashboard loaded with proper multi-currency logic:');
      // debugPrint('   Income: $incomeByCurrency');
      // debugPrint('   Expense: $expenseByCurrency');
      // debugPrint('   Balance (income currencies only): $balanceByCurrency');
      // debugPrint('   Expense-only: $expenseOnlyCurrencies');

      state = state.copyWith(
        totalIncomeByCurrency: incomeByCurrency,
        totalExpenseByCurrency: expenseByCurrency,
        balanceByCurrency: balanceByCurrency,
        expenseOnlyCurrencies: expenseOnlyCurrencies,
        monthTransactions: allTransactions,
        categoryNames: categoryNames,
        categoryColorValues: {
          for (final c in allCategories)
            if (c.colorValue != null) c.id: c.colorValue!,
        },
        upcomingBills: upcomingBills,
        todayTasks: todayTasks,
        upcomingServices: upcomingServices,
        assetNames: assetNameMap,
        assets: assetMap,
        isLoading: false,
      );
    } catch (e) {
      //debugPrint('❌ Dashboard error: $e');
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }

  void changeMonth(DateTime month) {
    state = state.copyWith(selectedMonth: month);
    loadDashboard();
  }
}

final dashboardProvider =
    StateNotifierProvider<DashboardController, DashboardState>(
      (ref) => DashboardController(),
    );
