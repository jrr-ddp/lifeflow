import 'package:isar_community/isar.dart';
import 'package:uuid/uuid.dart';
import '../../core/utils/duplicate_transactions.dart';
import '../local/isar_service.dart';
import '../models/recurring_transaction.dart';
import '../models/transaction.dart';
import 'transaction_repository.dart';

class RecurringTransactionRepository {
  final _uuid = const Uuid();
  final _transactionRepo = TransactionRepository();

  // Get all recurring transactions
  Future<List<RecurringTransaction>> getAll() async {
    final isar = IsarService.db;
    return await isar.recurringTransactions
        .where()
        .sortByNextDueDate()
        .findAll();
  }

  // Get active recurring transactions
  Future<List<RecurringTransaction>> getActive() async {
    final isar = IsarService.db;
    return await isar.recurringTransactions
        .filter()
        .isActiveEqualTo(true)
        .sortByNextDueDate()
        .findAll();
  }

  // Get by ID
  Future<RecurringTransaction?> getById(int id) async {
    final isar = IsarService.db;
    return await isar.recurringTransactions.get(id);
  }

  // Create recurring transaction
  Future<RecurringTransaction> create(RecurringTransaction recurring) async {
    final isar = IsarService.db;
    recurring.uid = _uuid.v4();
    recurring.createdAt = DateTime.now();
    recurring.updatedAt = DateTime.now();
    recurring.isActive = true;
    recurring.nextDueDate = recurring.startDate;

    await isar.writeTxn(() async {
      await isar.recurringTransactions.put(recurring);
    });

    return recurring;
  }

  // Update recurring transaction
  Future<RecurringTransaction> update(RecurringTransaction recurring) async {
    final isar = IsarService.db;
    recurring.updatedAt = DateTime.now();

    await isar.writeTxn(() async {
      await isar.recurringTransactions.put(recurring);
    });

    return recurring;
  }

  // Delete recurring transaction
  Future<void> delete(int id) async {
    final isar = IsarService.db;
    await isar.writeTxn(() async {
      await isar.recurringTransactions.delete(id);
    });
  }

  // Toggle active/inactive
  Future<void> toggleActive(int id) async {
    final recurring = await getById(id);
    if (recurring == null) return;

    recurring.isActive = !recurring.isActive;
    await update(recurring);
  }

  /// Manually records a recurring transaction right now (or on a chosen date).
  /// Used for "Record Early" — when salary arrives before the scheduled date —
  /// or for "Record Now" from the Recurring tab.
  ///
  /// Creates a confirmed (non-pending) Transaction, then advances the
  /// recurring's [lastGeneratedDate] and [nextDueDate].
  Future<void> recordNow(
    RecurringTransaction recurring, {
    required DateTime date,
    required double amount,
    String? note,
  }) async {
    final transaction = Transaction()
      ..type = recurring.type
      ..amount = amount
      ..currency = recurring.currency
      ..categoryId = recurring.categoryId
      ..scope = recurring.scope
      ..isPersonal = recurring.scope == TransactionScope.personal
      ..isPending = false
      ..recurringTransactionId = recurring.id
      ..accountId = recurring.accountId
      ..date = date
      ..note = note?.isNotEmpty == true
          ? note!
          : '${recurring.title} (Recorded)';

    await _transactionRepo.create(transaction);

    // Advance the schedule so the same occurrence isn't generated again
    recurring.lastGeneratedDate = date;
    recurring.nextDueDate = calculateNextDueDate(date, recurring.frequency);
    await update(recurring);
  }

  // Calculate next due date based on frequency
  DateTime calculateNextDueDate(
    DateTime current,
    RecurringFrequency frequency,
  ) {
    switch (frequency) {
      // Day-based frequencies: Duration arithmetic handles month/year rollover
      // correctly (e.g. Dec 31 + 1 day → Jan 1).
      case RecurringFrequency.daily:
        return current.add(const Duration(days: 1));
      case RecurringFrequency.weekly:
        return current.add(const Duration(days: 7));
      case RecurringFrequency.biWeekly:
        return current.add(const Duration(days: 14));

      // Month-based frequencies: must clamp the day to the last valid day of
      // the target month, otherwise Dart rolls over (e.g. May 31 + 1 month
      // becomes July 1 instead of June 30).
      case RecurringFrequency.monthly:
        return _addMonths(current, 1);
      case RecurringFrequency.quarterly:
        return _addMonths(current, 3);
      case RecurringFrequency.semiAnnually:
        return _addMonths(current, 6);
      case RecurringFrequency.yearly:
        return _addMonths(current, 12);
    }
  }

  /// Adds [months] to [date], clamping the day to the last valid day of the
  /// resulting month (e.g. Jan 31 + 1 month → Feb 28/29, not March 3).
  DateTime _addMonths(DateTime date, int months) {
    final rawMonth = date.month + months;
    final targetYear = date.year + (rawMonth - 1) ~/ 12;
    final targetMonth = ((rawMonth - 1) % 12) + 1;
    final maxDay = DateTime(targetYear, targetMonth + 1, 0).day; // last day
    return DateTime(targetYear, targetMonth, date.day.clamp(1, maxDay));
  }

  // Auto-generate due transactions
  // Auto-generate due transactions
  Future<int> generateDueTransactions() async {
    final activeRecurring = await getActive();
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    int generatedCount = 0;

    for (var recurring in activeRecurring) {
      // Check if we need to generate
      if (recurring.nextDueDate == null) continue;

      // Normalize nextDueDate to start of day for comparison
      final nextDue = DateTime(
        recurring.nextDueDate!.year,
        recurring.nextDueDate!.month,
        recurring.nextDueDate!.day,
      );

      if (nextDue.isAfter(today)) continue;

      // ✅ ADD THIS CHECK: Skip if already generated today or later
      if (recurring.lastGeneratedDate != null) {
        final lastGen = DateTime(
          recurring.lastGeneratedDate!.year,
          recurring.lastGeneratedDate!.month,
          recurring.lastGeneratedDate!.day,
        );

        // If last generation was today or in the future, skip
        if (!lastGen.isBefore(today)) {
          continue;
        }
      }

      // Check if end date passed
      if (recurring.endDate != null && nextDue.isAfter(recurring.endDate!)) {
        recurring.isActive = false;
        await update(recurring);
        continue;
      }

      // Generate transaction — pending if requiresConfirmation is set
      final transaction = Transaction()
        ..type = recurring.type
        ..amount = recurring.amount
        ..currency = recurring.currency
        ..categoryId = recurring.categoryId
        ..scope = recurring.scope
        ..isPersonal = recurring.scope == TransactionScope.personal
        ..isPending = recurring.requiresConfirmation
        ..recurringTransactionId = recurring.id
        ..accountId = recurring.accountId
        ..date = nextDue
        ..note = recurring.note != null
            ? '${recurring.note} (Auto-generated)'
            : '${recurring.title} (Auto-generated)';

      // Guard: never create a second identical entry for the same day (e.g.
      // the same rule saved twice, which doubled expenses every month).
      final sameDay = await _transactionRepo.getTransactionsInRange(
        nextDue,
        nextDue.add(const Duration(days: 1)),
      );
      final alreadyThere =
          sameDay.any((t) => sameGeneratedEntry(t, transaction));
      if (!alreadyThere) {
        await _transactionRepo.create(transaction);
        generatedCount++;
      }

      // Update next due date
      recurring.lastGeneratedDate = nextDue;
      recurring.nextDueDate = calculateNextDueDate(
        nextDue,
        recurring.frequency,
      );

      await update(recurring);
    }

    return generatedCount;
  }
}
