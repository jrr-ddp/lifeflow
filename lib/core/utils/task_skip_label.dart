import 'package:intl/intl.dart';

import '../../data/models/task_item.dart';

/// Labels for a skipped occurrence — including one "Catch up to today" skip
/// that covers several missed occurrences (e.g. Mon 9 – Thu 12 Nov).
extension TaskSkipLabel on TaskItem {
  /// Badge text: "Skipped", or "Skipped ×4" for a catch-up skip.
  String get skippedBadge {
    final n = skippedCount ?? 1;
    return n > 1 ? 'Skipped ×$n' : 'Skipped';
  }

  /// "Mon 9 – Thu 12 Nov · 4 missed" for a catch-up skip, otherwise null.
  String? get skippedRange {
    final from = dueDate;
    final to = skippedThrough;
    if (from == null || to == null) return null;
    final sameMonth = from.year == to.year && from.month == to.month;
    final fromText = DateFormat(sameMonth ? 'EEE d' : 'EEE d MMM').format(from);
    final toText = DateFormat('EEE d MMM').format(to);
    final yearText = to.year == DateTime.now().year ? '' : ' ${to.year}';
    return '$fromText – $toText$yearText · ${skippedCount ?? 2} missed';
  }
}
