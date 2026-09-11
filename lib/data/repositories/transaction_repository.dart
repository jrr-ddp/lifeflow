import 'package:isar_community/isar.dart';
import 'package:uuid/uuid.dart';
import '../local/isar_service.dart';
import '../models/transaction.dart';

class TransactionRepository {
  final _uuid = const Uuid();

  Future<List<Transaction>> getAll() async {
    final isar = IsarService.db;
    return await isar.transactions.where().sortByDateDesc().findAll();
  }

  Future<List<Transaction>> getByMonth(DateTime month) async {
    final isar = IsarService.db;
    final start = DateTime(month.year, month.month, 1);
    final end = DateTime(month.year, month.month + 1, 0, 23, 59, 59);

    return await isar.transactions
        .filter()
        .dateBetween(start, end)
        .sortByDateDesc()
        .findAll();
  }

  Future<List<Transaction>> getByType(TransactionType type) async {
    final isar = IsarService.db;
    return await isar.transactions
        .filter()
        .typeEqualTo(type)
        .sortByDateDesc()
        .findAll();
  }

  Future<double> getTotalByType(TransactionType type, DateTime month) async {
    final transactions = await getByMonth(month);
    return transactions
        .where((t) => t.type == type)
        .fold<double>(0.0, (sum, t) => sum + t.amount);
  }

  Future<Transaction?> getById(int id) async {
    final isar = IsarService.db;
    return await isar.transactions.get(id);
  }

  Future<void> create(Transaction transaction) async {
    if (transaction.amount <= 0) {
      throw ArgumentError('Amount must be greater than 0');
    }
    if (transaction.categoryId <= 0) {
      throw ArgumentError('Invalid category');
    }

    final isar = IsarService.db;
    transaction.uid = _uuid.v4();
    transaction.createdAt = DateTime.now();
    transaction.updatedAt = DateTime.now();

    await isar.writeTxn(() async {
      await isar.transactions.put(transaction);
    });
  }

  Future<void> update(Transaction transaction) async {
    final isar = IsarService.db;
    transaction.updatedAt = DateTime.now();

    await isar.writeTxn(() async {
      await isar.transactions.put(transaction);
    });
  }

  Future<void> delete(int id) async {
    final isar = IsarService.db;
    await isar.writeTxn(() async {
      await isar.transactions.delete(id);
    });
  }

  Future<List<Transaction>> getTransactionsInRange(
    DateTime startDate,
    DateTime endDate,
  ) async {
    final allTransactions = await getAll();

    return allTransactions.where((transaction) {
      return !transaction.date.isBefore(startDate) &&
          transaction.date.isBefore(endDate);
    }).toList();
  }

  /// Returns all pending (unconfirmed) transactions, sorted by date ascending
  /// so the most overdue ones appear first.
  /// Note: filters in-memory; Isar query method is available after build_runner.
  Future<List<Transaction>> getPending() async {
    final all = await getAll();
    return all.where((t) => t.isPending).toList()
      ..sort((a, b) => a.date.compareTo(b.date));
  }

  /// Confirms a pending transaction: marks it confirmed and applies the
  /// user-supplied actuals (date, amount, optional note).
  Future<void> confirmTransaction(
    int id, {
    required DateTime date,
    required double amount,
    String? note,
  }) async {
    final transaction = await getById(id);
    if (transaction == null) return;
    transaction.isPending = false;
    transaction.date = date;
    transaction.amount = amount;
    transaction.note = note;
    await update(transaction);
  }

  /// Pushes a pending transaction's expected [date] to [newDate] (a "skip /
  /// remind later"). The entry stays pending; only its date moves so its
  /// reminder resurfaces later instead of nagging every day.
  Future<void> snoozePending(int id, DateTime newDate) async {
    final transaction = await getById(id);
    if (transaction == null || !transaction.isPending) return;
    transaction.date = newDate;
    await update(transaction);
  }
}
