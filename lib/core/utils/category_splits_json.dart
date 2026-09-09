import '../../data/models/transaction.dart';

/// Encodes a transaction's category splits into the backup JSON shape:
/// a list of `{'categoryName': ..., 'amount': ...}` maps. Categories are
/// stored by name (not id) so a restore on a different device — where
/// category ids may differ — still resolves correctly. Returns null when
/// there are no splits, so the JSON key is omitted/null for a normal
/// single-category transaction.
List<Map<String, dynamic>>? encodeCategorySplitsJson(
  List<CategorySplit>? splits,
  String Function(int categoryId) categoryNameFor,
) {
  if (splits == null || splits.isEmpty) return null;
  return splits
      .map(
        (split) => {
          'categoryName': categoryNameFor(split.categoryId),
          'amount': split.amount,
        },
      )
      .toList();
}

/// Parses the backup JSON `categorySplits` value (a list of
/// `{'categoryName': ..., 'amount': ...}` maps, or null/absent) back into
/// a list of [CategorySplit]s. [resolveCategoryId] resolves a split's
/// category name to an id on this device (e.g. falling back to a default
/// category when the name isn't found). Returns null for null/empty/
/// malformed input, matching a normal single-category transaction.
List<CategorySplit>? decodeCategorySplitsJson(
  dynamic rawSplits,
  int Function(String categoryName) resolveCategoryId,
) {
  if (rawSplits is! List || rawSplits.isEmpty) return null;

  return rawSplits.map((raw) {
    final splitMap = raw as Map<String, dynamic>;
    final categoryName = splitMap['categoryName'] as String? ?? 'Other';
    final amount = (splitMap['amount'] as num?)?.toDouble() ?? 0.0;
    return CategorySplit()
      ..categoryId = resolveCategoryId(categoryName)
      ..amount = amount;
  }).toList();
}
