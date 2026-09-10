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

  final List<Bill> upcomingBills;
  final List<TaskItem> todayTasks;
  final List<ServiceRecord> upcomingServices;
  final Map<int, String> assetNames;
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
    this.upcomingBills = const [],
    this.todayTasks = const [],
    this.upcomingServices = const [],
    this.assetNames = const {},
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
    List<Bill>? upcomingBills,
    List<TaskItem>? todayTasks,
    List<ServiceRecord>? upcomingServices,
    Map<int, String>? assetNames,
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
      upcomingBills: upcomingBills ?? this.upcomingBills,
      todayTasks: todayTasks ?? this.todayTasks,
      upcomingServices: upcomingServices ?? this.upcomingServices,
      assetNames: assetNames ?? this.assetNames,
      isLoading: isLoading ?? this.isLoading,
      error: error,
      selectedMonth: selectedMonth ?? this.selectedMonth,
    );
  }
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

      // Load upcoming bills (next 7 days from TODAY)
      final now = DateTime.now();
      final nextWeek = now.add(const Duration(days: 7));

      final allBills = await _billRepo.getAll();
      final upcomingBills =
          allBills
              .where(
                (bill) =>
                    bill.status != BillStatus.paid &&
                    bill.nextDueDate.isAfter(now) &&
                    bill.nextDueDate.isBefore(nextWeek),
              )
              .toList()
            ..sort((a, b) => a.nextDueDate.compareTo(b.nextDueDate));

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

      // Load upcoming services (next 30 days)
      final next30Days = now.add(const Duration(days: 30));

      final allServices = await _serviceRepo.getAll();
      final upcomingServices =
          allServices
              .where(
                (service) =>
                    service.nextDueDate != null &&
                    service.nextDueDate!.isAfter(now) &&
                    service.nextDueDate!.isBefore(next30Days),
              )
              .toList()
            ..sort((a, b) => a.nextDueDate!.compareTo(b.nextDueDate!));

      // Preload asset names
      final assetIds = upcomingServices.map((s) => s.assetId).toSet();
      final allAssets = await _assetRepo.getAll();

      final assetNameMap = <int, String>{};
      for (final asset in allAssets) {
        if (assetIds.contains(asset.id)) {
          assetNameMap[asset.id] = asset.name;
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
        upcomingBills: upcomingBills,
        todayTasks: todayTasks,
        upcomingServices: upcomingServices,
        assetNames: assetNameMap,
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
