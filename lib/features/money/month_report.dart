import '../../core/utils/category_allocations.dart';
import '../../data/models/transaction.dart';

/// Everything the Reports tab shows for one month in one currency.
///
/// Pending (not yet confirmed) entries are left out, matching the Money
/// lists and the account balances. Category totals go through
/// [categoryAllocationsFor], so split transactions count per split.
class MonthReport {
  final DateTime month;
  final String currency;

  /// Total income (never filtered by category).
  final double income;

  /// Total expense, limited to the selected categories when filtering.
  final double expense;

  /// Expense per category id, largest first (filtered).
  final List<MapEntry<int, double>> categories;

  /// Expense per category id, largest first, ignoring the filter — used
  /// to build the filter list itself.
  final List<MapEntry<int, double>> allCategories;

  /// Same-filter expense in the month before, for the comparison.
  final double previousExpense;

  /// Days used for the daily average: days so far in the current month,
  /// or the full month length for a past month.
  final int days;

  final bool isFiltered;

  const MonthReport({
    required this.month,
    required this.currency,
    required this.income,
    required this.expense,
    required this.categories,
    required this.allCategories,
    required this.previousExpense,
    required this.days,
    required this.isFiltered,
  });

  double get balance => income - expense;

  /// Share of income kept, as a percentage; null when there is no income.
  double? get savingsRate => income > 0 ? balance / income * 100 : null;

  double get dailyAverage => days > 0 ? expense / days : 0;

  /// Change in spending vs the month before, as a percentage; null when
  /// there was nothing to compare with.
  double? get changeVsPrevious => previousExpense > 0
      ? (expense - previousExpense) / previousExpense * 100
      : null;

  bool get hasExpenses => allCategories.isNotEmpty;

  /// Currencies used by confirmed entries in [month], default first.
  static List<String> currenciesIn(
    Iterable<Transaction> transactions,
    DateTime month, {
    required String defaultCurrency,
  }) {
    final start = DateTime(month.year, month.month);
    final end = DateTime(month.year, month.month + 1);
    final set = <String>{
      for (final t in transactions)
        if (!t.isPending && !t.date.isBefore(start) && t.date.isBefore(end))
          t.currency,
    };
    return set.toList()..sort((a, b) {
      if (a == defaultCurrency) return -1;
      if (b == defaultCurrency) return 1;
      return a.compareTo(b);
    });
  }

  static MonthReport compute({
    required Iterable<Transaction> transactions,
    required DateTime month,
    required String currency,
    Set<int> selectedCategoryIds = const {},
    DateTime? now,
  }) {
    final today = now ?? DateTime.now();
    final start = DateTime(month.year, month.month);
    final end = DateTime(month.year, month.month + 1);
    final prevStart = DateTime(month.year, month.month - 1);
    final filtered = selectedCategoryIds.isNotEmpty;

    bool keep(int categoryId) =>
        !filtered || selectedCategoryIds.contains(categoryId);

    var income = 0.0;
    var expense = 0.0;
    var previous = 0.0;
    final byCat = <int, double>{};
    final allByCat = <int, double>{};

    for (final t in transactions) {
      if (t.isPending || t.currency != currency) continue;
      final inMonth = !t.date.isBefore(start) && t.date.isBefore(end);
      final inPrev = !t.date.isBefore(prevStart) && t.date.isBefore(start);
      if (!inMonth && !inPrev) continue;

      if (t.type == TransactionType.income) {
        if (inMonth) income += t.amount;
        continue;
      }
      for (final a in categoryAllocationsFor(t)) {
        if (inMonth) {
          allByCat[a.categoryId] = (allByCat[a.categoryId] ?? 0) + a.amount;
        }
        if (!keep(a.categoryId)) continue;
        if (inMonth) {
          expense += a.amount;
          byCat[a.categoryId] = (byCat[a.categoryId] ?? 0) + a.amount;
        } else {
          previous += a.amount;
        }
      }
    }

    List<MapEntry<int, double>> sorted(Map<int, double> m) =>
        m.entries.where((e) => e.value > 0).toList()
          ..sort((a, b) => b.value.compareTo(a.value));

    final daysInMonth = DateTime(month.year, month.month + 1, 0).day;
    final isCurrent = today.year == month.year && today.month == month.month;
    final isFuture = start.isAfter(today);

    return MonthReport(
      month: start,
      currency: currency,
      income: income,
      expense: expense,
      categories: sorted(byCat),
      allCategories: sorted(allByCat),
      previousExpense: previous,
      days: isFuture ? 0 : (isCurrent ? today.day : daysInMonth),
      isFiltered: filtered,
    );
  }
}
