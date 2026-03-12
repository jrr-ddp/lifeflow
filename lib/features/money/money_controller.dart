import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/repositories/transaction_repository.dart';
import '../../data/repositories/category_repository.dart';
import '../../data/models/transaction.dart';
import '../../data/models/category.dart';

class MoneyState {
  final List<Transaction> transactions;
  final List<Category> categories;
  final bool isLoading;
  final String? error;
  final DateTime selectedMonth;

  MoneyState({
    this.transactions = const [],
    this.categories = const [],
    this.isLoading = false,
    this.error,
    DateTime? selectedMonth,
  }) : selectedMonth = selectedMonth ?? DateTime.now();

  MoneyState copyWith({
    List<Transaction>? transactions,
    List<Category>? categories,
    bool? isLoading,
    String? error,
    DateTime? selectedMonth,
  }) {
    return MoneyState(
      transactions: transactions ?? this.transactions,
      categories: categories ?? this.categories,
      isLoading: isLoading ?? this.isLoading,
      error: error,
      selectedMonth: selectedMonth ?? this.selectedMonth,
    );
  }

  // Get expenses for selected month
  List<Transaction> get expenses {
    final startOfMonth = DateTime(selectedMonth.year, selectedMonth.month, 1);
    final endOfMonth = DateTime(
      selectedMonth.year,
      selectedMonth.month + 1,
      0,
      23,
      59,
      59,
    );

    return transactions
        .where(
          (t) =>
              t.type == TransactionType.expense &&
              !t.date.isBefore(startOfMonth) &&
              !t.date.isAfter(endOfMonth),
        )
        .toList()
      ..sort((a, b) => b.date.compareTo(a.date));
  }

  // Get incomes for selected month
  List<Transaction> get incomes {
    final startOfMonth = DateTime(selectedMonth.year, selectedMonth.month, 1);
    final endOfMonth = DateTime(
      selectedMonth.year,
      selectedMonth.month + 1,
      0,
      23,
      59,
      59,
    );

    return transactions
        .where(
          (t) =>
              t.type == TransactionType.income &&
              !t.date.isBefore(startOfMonth) &&
              !t.date.isAfter(endOfMonth),
        )
        .toList()
      ..sort((a, b) => b.date.compareTo(a.date));
  }

  // Total income for selected month
  double get totalIncome {
    return incomes.fold(0, (sum, t) => sum + t.amount);
  }

  // Total expense for selected month
  double get totalExpense {
    return expenses.fold(0, (sum, t) => sum + t.amount);
  }

  // Balance for selected month
  double get balance {
    return totalIncome - totalExpense;
  }
  // double get totalIncome => transactions
  //     .where((t) => t.type == TransactionType.income)
  //     .fold(0.0, (sum, t) => sum + t.amount);

  // double get totalExpense => transactions
  //     .where((t) => t.type == TransactionType.expense)
  //     .fold(0.0, (sum, t) => sum + t.amount);

  // List<Transaction> get expenses =>
  //     transactions.where((t) => t.type == TransactionType.expense).toList();

  List<Transaction> get income =>
      transactions.where((t) => t.type == TransactionType.income).toList();

  // Get recent unique transactions (last 5 different categories)
  List<Transaction> get recentTransactions {
    // Get all transactions, sorted by date (newest first)
    final allTransactions = [...transactions]
      ..sort((a, b) => b.date.compareTo(a.date));

    // Track seen categories to avoid duplicates
    final seenCategories = <int>{};
    final recent = <Transaction>[];

    for (final transaction in allTransactions) {
      if (!seenCategories.contains(transaction.categoryId) &&
          recent.length < 5) {
        seenCategories.add(transaction.categoryId);
        recent.add(transaction);
      }
      if (recent.length >= 5) break;
    }

    return recent;
  }
}

class MoneyController extends StateNotifier<MoneyState> {
  MoneyController() : super(MoneyState());

  final _transactionRepo = TransactionRepository();
  final _categoryRepo = CategoryRepository();

  Future<void> loadData() async {
    state = state.copyWith(isLoading: true, error: null);

    try {
      final transactions = await _transactionRepo.getAll();
      final categories = await _categoryRepo.getAll();

      state = state.copyWith(
        transactions: transactions,
        categories: categories,
        isLoading: false,
      );
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }

  //Change selected month
  void changeMonth(DateTime month) {
    state = state.copyWith(selectedMonth: month);
  }

  /// Fetch transactions for a specific month range
  Future<List<Transaction>> getTransactionsForMonth(
    DateTime startDate,
    DateTime endDate,
  ) async {
    // Use the existing transaction repository
    return await _transactionRepo.getTransactionsInRange(startDate, endDate);
  }

  Future<void> deleteTransaction(int id) async {
    try {
      await _transactionRepo.delete(id);
      await loadData(); // Refresh data
    } catch (e) {
      state = state.copyWith(error: e.toString());
    }
  }

  // void changeMonth(DateTime month) {
  //   state = state.copyWith(selectedMonth: month);
  //   loadData();
  // }
}

final moneyProvider = StateNotifierProvider<MoneyController, MoneyState>(
  (ref) => MoneyController(),
);
