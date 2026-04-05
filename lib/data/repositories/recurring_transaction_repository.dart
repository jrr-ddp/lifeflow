import 'package:isar/isar.dart';
import 'package:uuid/uuid.dart';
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
      case RecurringFrequency.daily:
        return DateTime(current.year, current.month, current.day + 1);
      case RecurringFrequency.weekly:
        return DateTime(current.year, current.month, current.day + 7);
      case RecurringFrequency.biWeekly:
        return DateTime(current.year, current.month, current.day + 14);
      case RecurringFrequency.monthly:
        return DateTime(current.year, current.month + 1, current.day);
      case RecurringFrequency.quarterly:
        return DateTime(current.year, current.month + 3, current.day);
      case RecurringFrequency.semiAnnually:
        return DateTime(current.year, current.month + 6, current.day);
      case RecurringFrequency.yearly:
        return DateTime(current.year + 1, current.month, current.day);
    }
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
          print(
            '⏭️ Skipping ${recurring.title} - already generated on $lastGen',
          );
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
        ..date = nextDue
        ..note = recurring.note != null
            ? '${recurring.note} (Auto-generated)'
            : '${recurring.title} (Auto-generated)';

      await _transactionRepo.create(transaction);
      generatedCount++;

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
