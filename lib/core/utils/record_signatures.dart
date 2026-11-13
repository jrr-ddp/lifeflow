import '../../data/models/transaction.dart';
import '../../data/models/bill.dart';
import '../../data/models/asset.dart';
import '../../data/models/service_record.dart';
import '../../data/models/recurring_transaction.dart';
import '../../data/models/transfer.dart';
import '../../data/models/task_item.dart';

/// Content-based signatures shared by BackupService (JSON restore) and
/// CsvImportService (CSV/ZIP import) so a Merge-mode restore — or
/// re-importing the same CSV/ZIP export twice — doesn't duplicate records
/// that have no stable cross-device ID to key on. Deliberately ignore
/// createdAt/updatedAt, which are always rewritten to DateTime.now() on
/// import. See docs/money-category-change-checklist.md if a signature needs
/// to grow alongside a new Transaction/category field.
String assetSignature(Asset a) => '${a.name}_${a.group.index}';

/// Calendar day only (not the exact time): a backup keeps milliseconds, CSV
/// keeps seconds (older CSV exports only the date), so matching on the exact
/// time let the same expense come back as a second copy. Several identical
/// transactions on one day are still kept — SignatureLedger counts copies.
String transactionSignature(Transaction t) =>
    '${t.type.index}_${_day(t.date)}_${t.amount}_'
    '${t.currency}_${t.categoryId}_${(t.note ?? '').trim()}';

String _day(DateTime d) => '${d.year}-${d.month}-${d.day}';

String billSignature(Bill b) =>
    '${b.name}_${b.amount}_${b.currency}_${b.dueDate.millisecondsSinceEpoch}';

String serviceSignature(ServiceRecord s) =>
    '${s.assetId}_${s.serviceType}_${s.lastServiceDate.millisecondsSinceEpoch}';

String recurringSignature(RecurringTransaction r) =>
    '${r.title}_${r.amount}_${r.startDate.millisecondsSinceEpoch}_'
    '${r.frequency.index}';

String transferSignature(Transfer t) =>
    '${t.fromAccountId}_${t.toAccountId}_${t.amount}_'
    '${t.date.millisecondsSinceEpoch}';

/// Signature for a task.
///
/// How tasks are stored: a recurring task is a *series* (one seriesId) with
/// one row per occurrence — at most one pending row, plus a completed/skipped
/// row for every past occurrence. Completing an occurrence creates the next
/// one with the same seriesId and the next due date. Many tasks can share a
/// title ("Kung Fu" Mon/Wed/Fri, a second "Kung Fu" series on Saturdays,
/// daily "Fitness"), so the title alone NEVER identifies a recurring task.
///
///  - Recurring: seriesId + due date — i.e. "this exact occurrence of this
///    exact series". Two series with the same name have different seriesIds;
///    occurrences on different days have different due dates. This holds
///    even when due date is empty (weekly tasks can be saved with repeat
///    days but no due date). Legacy rows without a seriesId fall back to the
///    full schedule (type, interval, repeat days) + due date.
///  - One-off: title + task type + due date. Same-name one-off tasks on
///    different dates/times stay distinct.
///
/// Completion state, description and sub-tasks are deliberately excluded:
/// they're routinely edited after a backup is taken, and an edited task must
/// still be recognised as "the same task" or a Merge restore would fork a
/// second copy of it. Genuinely identical rows inside one file are still all
/// imported — [SignatureLedger] counts copies instead of collapsing them.
///
/// Pass [ignoreSeriesId] for CSV import: the CSV format has no seriesId or
/// repeat-days column, so both sides are keyed only on what CSV carries.
String taskSignature(TaskItem t, {bool ignoreSeriesId = false}) {
  final dateKey = t.dueDate?.millisecondsSinceEpoch.toString() ?? 'none';
  if (t.isRecurring) {
    if (t.seriesId != null && !ignoreSeriesId) {
      return 'series_${t.seriesId}_$dateKey';
    }
    final days =
        ignoreSeriesId ? '' : ([...t.recurrenceDays]..sort()).join(',');
    return 'legacy_${t.title}_${t.recurrenceType.index}_'
        '${t.recurrenceInterval}_${days}_$dateKey';
  }
  return 'task_${t.title.trim().toLowerCase()}_${t.taskType.index}_$dateKey';
}

/// Count-based duplicate detector used by Merge restore and CSV import.
///
/// Seeded with the signatures of records already on the device. Each
/// incoming record with a matching signature "uses up" one existing copy and
/// is skipped; once the existing copies are used up, further identical
/// records are imported. So:
///  - restoring/importing the same file twice adds nothing the second time;
///  - two genuinely identical records inside one backup (e.g. two identical
///    coffees logged at the same minute) are both kept, instead of being
///    collapsed into one as a plain Set-based check would do.
class SignatureLedger {
  SignatureLedger(Iterable<String> existing) {
    for (final s in existing) {
      _available[s] = (_available[s] ?? 0) + 1;
    }
  }

  final Map<String, int> _available = {};
  int _skipped = 0;

  /// Number of incoming records reported as duplicates so far.
  int get skipped => _skipped;

  /// Returns true if [signature] matches an existing record not yet claimed
  /// by an earlier incoming record, i.e. the caller should skip it.
  bool isDuplicate(String signature) {
    final left = _available[signature] ?? 0;
    if (left <= 0) return false;
    _available[signature] = left - 1;
    _skipped++;
    return true;
  }
}
