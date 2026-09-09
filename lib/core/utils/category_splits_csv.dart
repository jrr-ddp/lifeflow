import '../../data/models/transaction.dart';

/// Encodes a transaction's category splits into the pipe-delimited
/// `CategorySplits` CSV column format: `Name:Amount|Name:Amount`.
/// Returns an empty string when there are no splits (the normal case for
/// a single-category transaction, so the column stays blank).
String encodeCategorySplitsCsv(
  List<CategorySplit>? splits,
  Map<int, String> categoryNamesById,
) {
  if (splits == null || splits.isEmpty) return '';
  return splits
      .map(
        (split) =>
            '${categoryNamesById[split.categoryId] ?? 'Unknown'}:${split.amount.toStringAsFixed(2)}',
      )
      .join('|');
}

/// Parses a `CategorySplits` CSV column value (`Name:Amount|Name:Amount`)
/// back into a list of [CategorySplit]s. [resolveCategoryId] resolves a
/// split's category name to an id (e.g. via a case-insensitive lookup,
/// falling back to a default category). Returns an empty list for blank
/// input.
List<CategorySplit> decodeCategorySplitsCsv(
  String raw,
  int Function(String categoryName) resolveCategoryId,
) {
  final trimmed = raw.trim();
  if (trimmed.isEmpty) return [];

  return trimmed.split('|').map((entry) {
    final parts = entry.split(':');
    final amount = parts.length > 1 ? double.tryParse(parts.last) ?? 0 : 0.0;
    return CategorySplit()
      ..categoryId = resolveCategoryId(parts.first)
      ..amount = amount;
  }).toList();
}
