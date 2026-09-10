/// One value the user has entered in a field before, with the timestamp of
/// that entry so more recent spellings win ties.
class SuggestionSample {
  const SuggestionSample(this.value, this.lastUsed);

  final String value;
  final DateTime lastUsed;
}

/// Turns raw past values into a ranked, de-duplicated suggestion list.
///
/// - trims each value and drops blanks
/// - de-duplicates case-insensitively, keeping the spelling from the most
///   recent sample
/// - when [query] is non-empty, keeps only values that *contain* it
///   (case-insensitive); values that *start with* the query rank first
/// - otherwise orders by frequency, then recency, then alphabetically
/// - caps the list at [limit]
///
/// Pure and synchronous so it can be unit-tested without a database.
List<String> rankSuggestions(
  Iterable<SuggestionSample> samples, {
  String query = '',
  int limit = 8,
}) {
  final q = query.trim().toLowerCase();

  final byKey = <String, _Agg>{};
  for (final s in samples) {
    final trimmed = s.value.trim();
    if (trimmed.isEmpty) continue;
    final key = trimmed.toLowerCase();
    final existing = byKey[key];
    if (existing == null) {
      byKey[key] = _Agg(display: trimmed, count: 1, lastUsed: s.lastUsed);
    } else {
      existing.count++;
      if (s.lastUsed.isAfter(existing.lastUsed)) {
        existing.lastUsed = s.lastUsed;
        existing.display = trimmed;
      }
    }
  }

  final matches = byKey.values.where((a) {
    if (q.isEmpty) return true;
    final lower = a.display.toLowerCase();
    if (lower == q) return false; // exact current value — nothing to suggest
    return lower.contains(q);
  }).toList();

  matches.sort((a, b) {
    if (q.isNotEmpty) {
      final aStarts = a.display.toLowerCase().startsWith(q);
      final bStarts = b.display.toLowerCase().startsWith(q);
      if (aStarts != bStarts) return aStarts ? -1 : 1;
    }
    if (a.count != b.count) return b.count.compareTo(a.count);
    final byRecency = b.lastUsed.compareTo(a.lastUsed);
    if (byRecency != 0) return byRecency;
    return a.display.toLowerCase().compareTo(b.display.toLowerCase());
  });

  return [for (final a in matches.take(limit)) a.display];
}

class _Agg {
  _Agg({required this.display, required this.count, required this.lastUsed});

  String display;
  int count;
  DateTime lastUsed;
}
