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
  final Map<int, String> assetNames; // ✅ NEW: Preloaded asset names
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
    this.assetNames = const {}, // ✅ NEW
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
    Map<int, String>? assetNames, // ✅ NEW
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
      assetNames: assetNames ?? this.assetNames, // ✅ NEW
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
  final _assetRepo = AssetRepository(); // ✅ NEW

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

      // ✅ OPTIMIZATION: Preload asset names for all services
      final assetIds = upcomingServices.map((s) => s.assetId).toSet();
      final allAssets = await _assetRepo.getAll();

      final assetNameMap = <int, String>{};
      for (final asset in allAssets) {
        if (assetIds.contains(asset.id)) {
          assetNameMap[asset.id] = asset.name;
        }
      }

      print(
        '✅ Dashboard loaded: ${upcomingServices.length} services, ${assetNameMap.length} assets preloaded',
      );

      state = state.copyWith(
        totalIncome: income,
        totalExpense: expense,
        balance: income - expense,
        upcomingBills: upcomingBills,
        todayTasks: todayTasks,
        upcomingServices: upcomingServices,
        assetNames: assetNameMap, // ✅ NEW: Store preloaded names
        isLoading: false,
      );
    } catch (e) {
      print('❌ Dashboard error: $e');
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
