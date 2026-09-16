import '../../data/models/transaction.dart';
import '../../data/models/bill.dart';
import '../../data/models/asset.dart';
import '../../data/models/service_record.dart';
import '../../data/models/recurring_transaction.dart';
import '../../data/models/transfer.dart';

/// Content-based signatures shared by BackupService (JSON restore) and
/// CsvImportService (CSV/ZIP import) so a Merge-mode restore — or
/// re-importing the same CSV/ZIP export twice — doesn't duplicate records
/// that have no stable cross-device ID to key on. Deliberately ignore
/// createdAt/updatedAt, which are always rewritten to DateTime.now() on
/// import. See docs/money-category-change-checklist.md if a signature needs
/// to grow alongside a new Transaction/category field.
String assetSignature(Asset a) => '${a.name}_${a.group.index}';

String transactionSignature(Transaction t) =>
    '${t.type.index}_${t.date.millisecondsSinceEpoch}_${t.amount}_'
    '${t.currency}_${t.categoryId}_${t.note ?? ''}';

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
