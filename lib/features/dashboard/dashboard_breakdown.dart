library;

import '../../core/utils/category_allocations.dart';
import '../../data/models/transaction.dart';

/// One category's contribution to a month's income or expense total.
class CategoryBreakdownRow {
  const CategoryBreakdownRow({
    required this.categoryId,
    required this.name,
    required this.amount,
    required this.fraction,
  });

  final int categoryId;
  final String name;

  /// Total for this category, in the requested currency.
  final double amount;

  /// [amount] as a share (0..1) of the grand total across all rows.
  final double fraction;
}

/// Per-category totals for one [type] of transaction in a single [currencyCode],
/// sorted by amount descending (ties broken by name).
///
/// Mirrors the dashboard summary cards: it sums via [categoryAllocationsFor] so
/// split transactions are attributed per category without double-counting, and
/// it applies **no pending filter** — the dashboard Income/Expense card totals
/// don't filter pending either, so the breakdown reconciles with the number on
/// the card. Callers pass the month's transactions (already date-scoped).
List<CategoryBreakdownRow> buildCategoryBreakdown({
  required List<Transaction> transactions,
  required TransactionType type,
  required String currencyCode,
  required Map<int, String> categoryNamesById,
}) {
  final totals = <int, double>{};
  for (final t in transactions) {
    if (t.type != type || t.currency != currencyCode) continue;
    for (final alloc in categoryAllocationsFor(t)) {
      totals[alloc.categoryId] = (totals[alloc.categoryId] ?? 0) + alloc.amount;
    }
  }

  final grand = totals.values.fold<double>(0, (sum, v) => sum + v);

  final rows = totals.entries
      .map(
        (e) => CategoryBreakdownRow(
          categoryId: e.key,
          name: categoryNamesById[e.key] ?? 'Uncategorised',
          amount: e.value,
          fraction: grand == 0 ? 0 : e.value / grand,
        ),
      )
      .toList()
    ..sort((a, b) {
      final byAmount = b.amount.compareTo(a.amount);
      if (byAmount != 0) return byAmount;
      return a.name.toLowerCase().compareTo(b.name.toLowerCase());
    });

  return rows;
}
