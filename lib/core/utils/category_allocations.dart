import '../../data/models/transaction.dart';

/// One category's share of a transaction's amount.
class CategoryAllocation {
  final int categoryId;
  final double amount;

  const CategoryAllocation({required this.categoryId, required this.amount});
}

/// Returns the per-category amount breakdown for [transaction]: its
/// `categorySplits` when the transaction is split across multiple
/// categories, otherwise a single allocation for its primary category
/// covering the full amount.
///
/// This is the single place that understands "how much of this
/// transaction belongs to which category" — used for category totals in
/// Reports and for category-based search/filtering, so both stay
/// consistent as split-transaction support evolves.
List<CategoryAllocation> categoryAllocationsFor(Transaction transaction) {
  final splits = transaction.categorySplits;
  if (splits != null && splits.isNotEmpty) {
    return splits
        .map(
          (split) => CategoryAllocation(
            categoryId: split.categoryId,
            amount: split.amount,
          ),
        )
        .toList();
  }
  return [
    CategoryAllocation(
      categoryId: transaction.categoryId,
      amount: transaction.amount,
    ),
  ];
}

/// Whether [transaction] references [categoryId] — either as its primary
/// category or within one of its category splits. Used to detect whether
/// a category is "in use" before it's deleted.
bool transactionReferencesCategory(Transaction transaction, int categoryId) {
  if (transaction.categoryId == categoryId) return true;
  return transaction.categorySplits?.any(
        (split) => split.categoryId == categoryId,
      ) ??
      false;
}

/// Reassigns every reference to [fromId] on [transaction] — its primary
/// category and any matching category splits — to [toId], mutating the
/// transaction in place. Returns true if anything was changed, so the
/// caller knows whether the transaction needs to be persisted.
bool reassignCategoryReferences(
  Transaction transaction, {
  required int fromId,
  required int toId,
}) {
  var changed = false;
  if (transaction.categoryId == fromId) {
    transaction.categoryId = toId;
    changed = true;
  }
  for (final split in transaction.categorySplits ?? const []) {
    if (split.categoryId == fromId) {
      split.categoryId = toId;
      changed = true;
    }
  }
  return changed;
}
