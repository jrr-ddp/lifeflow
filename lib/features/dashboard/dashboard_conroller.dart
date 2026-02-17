import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/repositories/transaction_repository.dart';
import '../../data/repositories/bill_repository.dart';
import '../../data/repositories/task_repository.dart';
import '../../data/repositories/service_repository.dart';
import '../../data/models/transaction.dart';
import '../../data/models/bill.dart';
import '../../data/models/task_item.dart';
import '../../data/models/service_record.dart';

class DashboardState {
  final double totalIncome;
  final double totalExpense;
  final double balance;
  final List<Bill> upcomingBills;
  final List<TaskItem> todayTasks;
  final List<ServiceRecord> upcomingServices;
  final bool isLoading;
  final String? error;
  final DateTime? selectedMonth;

  DashboardState({
    this.totalIncome = 0.0,
    this.totalExpense = 0.0,
    this.balance = 0.0,
    this.upcomingBills = const [],
    this.todayTasks = const [],
    this.upcomingServices = const [],
    this.isLoading = false,
    this.error,
    this.selectedMonth,
  });

  DashboardState copyWith({
    double? totalIncome,
    double? totalExpense,
    double? balance,
    List<Bill>? upcomingBills,
    List<TaskItem>? todayTasks,
    List<ServiceRecord>? upcomingServices,
    bool? isLoading,
    String? error,
    DateTime? selectedMonth,
  }) {
    return DashboardState(
      totalIncome: totalIncome ?? this.totalIncome,
      totalExpense: totalExpense ?? this.totalExpense,
      balance: balance ?? this.balance,
      upcomingBills: upcomingBills ?? this.upcomingBills,
      todayTasks: todayTasks ?? this.todayTasks,
      upcomingServices: upcomingServices ?? this.upcomingServices,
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

  Future<void> loadDashboard() async {
    state = state.copyWith(isLoading: true, error: null);

    try {
      final month = state.selectedMonth ?? DateTime.now();
      final currentMonth = DateTime(month.year, month.month, 1);

      // Load monthly totals for selected month
      final income = await _transactionRepo.getTotalByType(
        TransactionType.income,
        currentMonth,
      );
      final expense = await _transactionRepo.getTotalByType(
        TransactionType.expense,
        currentMonth,
      );

      // Load upcoming bills (next 7 days)
      final bills = await _billRepo.getUpcoming(7);

      // Load today's tasks
      final tasks = await _taskRepo.getToday();

      // Load upcoming services (next 30 days)
      final services = await _serviceRepo.getUpcoming(30);

      state = state.copyWith(
        totalIncome: income,
        totalExpense: expense,
        balance: income - expense,
        upcomingBills: bills,
        todayTasks: tasks,
        upcomingServices: services,
        isLoading: false,
      );
    } catch (e) {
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
