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

  double get totalIncome => transactions
      .where((t) => t.type == TransactionType.income)
      .fold(0.0, (sum, t) => sum + t.amount);

  double get totalExpense => transactions
      .where((t) => t.type == TransactionType.expense)
      .fold(0.0, (sum, t) => sum + t.amount);

  List<Transaction> get expenses =>
      transactions.where((t) => t.type == TransactionType.expense).toList();

  List<Transaction> get income =>
      transactions.where((t) => t.type == TransactionType.income).toList();
}

class MoneyController extends StateNotifier<MoneyState> {
  MoneyController() : super(MoneyState());

  final _transactionRepo = TransactionRepository();
  final _categoryRepo = CategoryRepository();

  Future<void> loadData() async {
    state = state.copyWith(isLoading: true, error: null);

    try {
      final transactions = await _transactionRepo.getByMonth(
        state.selectedMonth,
      );
      final categories = await _categoryRepo.getByType(CategoryType.money);

      state = state.copyWith(
        transactions: transactions,
        categories: categories,
        isLoading: false,
      );
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }

  Future<void> deleteTransaction(int id) async {
    try {
      await _transactionRepo.delete(id);
      await loadData(); // Refresh data
    } catch (e) {
      state = state.copyWith(error: e.toString());
    }
  }

  void changeMonth(DateTime month) {
    state = state.copyWith(selectedMonth: month);
    loadData();
  }
}

final moneyProvider = StateNotifierProvider<MoneyController, MoneyState>(
  (ref) => MoneyController(),
);
