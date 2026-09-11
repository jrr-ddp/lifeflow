import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/repositories/transaction_repository.dart';
import '../../data/repositories/category_repository.dart';
import '../../data/repositories/recurring_transaction_repository.dart';
import '../../data/models/transaction.dart';
import '../../data/models/recurring_transaction.dart';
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
              !t.isPending &&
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
              !t.isPending &&
              !t.date.isBefore(startOfMonth) &&
              !t.date.isAfter(endOfMonth),
        )
        .toList()
      ..sort((a, b) => b.date.compareTo(a.date));
  }

  // ✅ Total income BY CURRENCY for selected month
  Map<String, double> get totalIncomeByCurrency {
    final result = <String, double>{};
    for (final transaction in incomes) {
      final currency = transaction.currency;
      result[currency] = (result[currency] ?? 0) + transaction.amount;
    }
    return result;
  }

  // ✅ Total expense BY CURRENCY for selected month
  Map<String, double> get totalExpenseByCurrency {
    final result = <String, double>{};
    for (final transaction in expenses) {
      final currency = transaction.currency;
      result[currency] = (result[currency] ?? 0) + transaction.amount;
    }
    return result;
  }

  // ✅ FINAL LOGIC: Balance ONLY for currencies with INCOME
  Map<String, double> get balanceByCurrency {
    final result = <String, double>{};

    // Only calculate balance for currencies that have income
    totalIncomeByCurrency.forEach((currency, income) {
      final expense = totalExpenseByCurrency[currency] ?? 0;
      result[currency] = income - expense;
    });

    return result;
  }

  // ✅ NEW: Expense-only currencies (for "Total Spent" section)
  Map<String, double> get expenseOnlyCurrencies {
    final result = <String, double>{};

    // Get currencies that have expense but NO income
    totalExpenseByCurrency.forEach((currency, expense) {
      if (!totalIncomeByCurrency.containsKey(currency)) {
        result[currency] = expense;
      }
    });

    return result;
  }

  List<Transaction> get income =>
      transactions.where((t) => t.type == TransactionType.income).toList();

  /// Pending income entries awaiting confirmation, scoped to [selectedMonth]
  /// (sorted by date asc). See [_pendingFor].
  List<Transaction> get pendingIncomes => _pendingFor(TransactionType.income);

  /// Pending expense entries awaiting confirmation, scoped to [selectedMonth]
  /// (sorted by date asc). See [_pendingFor].
  List<Transaction> get pendingExpenses => _pendingFor(TransactionType.expense);

  /// Pending entries of [type] relevant to the month being viewed.
  ///
  /// An entry that isn't due yet (its expected date, possibly pushed forward
  /// by "Skip / Remind later", is still in the future) never shows — that's
  /// the whole point of skipping it. Once it's due, it's shown when its
  /// expected date falls inside [selectedMonth], or — when [selectedMonth] is
  /// the real current month — when it is overdue (expected date before today)
  /// and still unconfirmed, so a late confirmation isn't lost by navigating
  /// away from its original month.
  List<Transaction> _pendingFor(TransactionType type) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final startOfMonth = DateTime(selectedMonth.year, selectedMonth.month, 1);
    final endOfMonth = DateTime(
      selectedMonth.year,
      selectedMonth.month + 1,
      0,
      23,
      59,
      59,
    );
    final viewingCurrentMonth =
        selectedMonth.year == now.year && selectedMonth.month == now.month;

    return transactions.where((t) {
      if (!t.isPending || t.type != type) return false;

      // Not due yet (e.g. snoozed to a future date) → stay hidden everywhere
      // until that date arrives.
      final dueDate = DateTime(t.date.year, t.date.month, t.date.day);
      if (dueDate.isAfter(today)) return false;

      final inSelectedMonth =
          !t.date.isBefore(startOfMonth) && !t.date.isAfter(endOfMonth);
      if (inSelectedMonth) return true;
      // Overdue and still pending → also surface it in the current month.
      return viewingCurrentMonth;
    }).toList()
      ..sort((a, b) => a.date.compareTo(b.date));
  }

  // Get recent unique transactions (last 5 different categories)
  List<Transaction> get recentTransactions {
    final allTransactions = [...transactions]
      ..sort((a, b) => b.date.compareTo(a.date));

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
  MoneyController({
    TransactionRepository? transactionRepo,
    CategoryRepository? categoryRepo,
  })  : _transactionRepo = transactionRepo ?? TransactionRepository(),
        _categoryRepo = categoryRepo ?? CategoryRepository(),
        super(MoneyState());

  final TransactionRepository _transactionRepo;
  final CategoryRepository _categoryRepo;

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

  void changeMonth(DateTime month) {
    state = state.copyWith(selectedMonth: month);
  }

  Future<List<Transaction>> getTransactionsForMonth(
    DateTime startDate,
    DateTime endDate,
  ) async {
    return await _transactionRepo.getTransactionsInRange(startDate, endDate);
  }

  Future<void> deleteTransaction(int id) async {
    try {
      await _transactionRepo.delete(id);
      await loadData();
    } catch (e) {
      state = state.copyWith(error: e.toString());
    }
  }

  /// Confirms a pending transaction with the user-supplied actuals.
  Future<void> confirmPendingTransaction(
    int id, {
    required DateTime date,
    required double amount,
    String? note,
  }) async {
    try {
      await _transactionRepo.confirmTransaction(
        id,
        date: date,
        amount: amount,
        note: note,
      );
      await loadData();
    } catch (e) {
      state = state.copyWith(error: e.toString());
    }
  }

  /// Records a recurring transaction immediately (Record Now / Record Early).
  Future<void> recordNow(
    RecurringTransaction recurring, {
    required DateTime date,
    required double amount,
    String? note,
  }) async {
    try {
      await RecurringTransactionRepository().recordNow(
        recurring,
        date: date,
        amount: amount,
        note: note,
      );
      await loadData();
    } catch (e) {
      state = state.copyWith(error: e.toString());
    }
  }
}

final moneyProvider = StateNotifierProvider<MoneyController, MoneyState>(
  (ref) => MoneyController(),
);
