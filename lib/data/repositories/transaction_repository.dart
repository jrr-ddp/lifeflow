import 'package:isar/isar.dart';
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
}
