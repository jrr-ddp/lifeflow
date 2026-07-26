import 'package:isar_community/isar.dart';
import 'package:uuid/uuid.dart';
import '../local/isar_service.dart';
import '../models/transfer.dart';

class TransferRepository {
  final _uuid = const Uuid();

  // ─── Read ────────────────────────────────────────────────────────────────

  Future<List<Transfer>> getAll() async {
    final isar = IsarService.db;
    return isar.transfers.where().sortByDateDesc().findAll();
  }

  Future<Transfer?> getById(int id) async {
    final isar = IsarService.db;
    return isar.transfers.get(id);
  }

  Future<List<Transfer>> getByMonth(DateTime month) async {
    final isar = IsarService.db;
    final start = DateTime(month.year, month.month, 1);
    final end = DateTime(month.year, month.month + 1, 0, 23, 59, 59);

    return isar.transfers
        .filter()
        .dateBetween(start, end)
        .sortByDateDesc()
        .findAll();
  }

  /// All transfers that involve a given account (sent or received).
  Future<List<Transfer>> getByAccount(int accountId) async {
    final isar = IsarService.db;

    final sent = await isar.transfers
        .filter()
        .fromAccountIdEqualTo(accountId)
        .findAll();
    final received = await isar.transfers
        .filter()
        .toAccountIdEqualTo(accountId)
        .findAll();

    final all = [...sent, ...received];
    all.sort((a, b) => b.date.compareTo(a.date));
    return all;
  }

  // ─── Write ───────────────────────────────────────────────────────────────

  Future<void> create(Transfer transfer) async {
    if (transfer.amount <= 0) {
      throw ArgumentError('Transfer amount must be greater than 0');
    }
    if (transfer.fromAccountId == transfer.toAccountId) {
      throw ArgumentError('Cannot transfer to the same account');
    }

    final isar = IsarService.db;
    transfer.uid = _uuid.v4();
    transfer.createdAt = DateTime.now();

    await isar.writeTxn(() async {
      await isar.transfers.put(transfer);
    });
  }

  Future<void> update(Transfer transfer) async {
    if (transfer.amount <= 0) {
      throw ArgumentError('Transfer amount must be greater than 0');
    }
    if (transfer.fromAccountId == transfer.toAccountId) {
      throw ArgumentError('Cannot transfer to the same account');
    }

    final isar = IsarService.db;
    await isar.writeTxn(() async {
      await isar.transfers.put(transfer);
    });
  }

  Future<void> delete(int id) async {
    final isar = IsarService.db;
    await isar.writeTxn(() async {
      await isar.transfers.delete(id);
    });
  }
}
