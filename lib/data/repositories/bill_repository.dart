import 'package:isar/isar.dart';
import 'package:uuid/uuid.dart';
import '../local/isar_service.dart';
import '../models/bill.dart';

class BillRepository {
  final _uuid = const Uuid();

  Future<List<Bill>> getAll() async {
    final isar = IsarService.db;
    return await isar.bills.where().sortByNextDueDate().findAll();
  }

  Future<List<Bill>> getUpcoming(int days) async {
    final isar = IsarService.db;
    final now = DateTime.now();
    final future = now.add(Duration(days: days));

    return await isar.bills
        .filter()
        .nextDueDateBetween(now, future)
        .sortByNextDueDate()
        .findAll();
  }

  Future<List<Bill>> getByStatus(BillStatus status) async {
    final isar = IsarService.db;
    return await isar.bills
        .filter()
        .statusEqualTo(status)
        .sortByNextDueDate()
        .findAll();
  }

  Future<Bill?> getById(int id) async {
    final isar = IsarService.db;
    return await isar.bills.get(id);
  }

  Future<void> create(Bill bill) async {
    final isar = IsarService.db;
    bill.uid = _uuid.v4();
    bill.createdAt = DateTime.now();
    bill.updatedAt = DateTime.now();

    // Set initial nextDueDate
    bill.nextDueDate = bill.dueDate;

    await isar.writeTxn(() async {
      await isar.bills.put(bill);
    });
  }

  Future<void> update(Bill bill) async {
    final isar = IsarService.db;
    bill.updatedAt = DateTime.now();

    await isar.writeTxn(() async {
      await isar.bills.put(bill);
    });
  }

  // Future<void> markAsPaid(int id) async {
  //   final isar = IsarService.db;
  //   final bill = await getById(id);
  //   if (bill == null) return;

  //   bill.status = BillStatus.paid;
  //   bill.lastPaidAt = DateTime.now();

  //   // Calculate next due date for recurring bills
  //   if (bill.recurrence == BillRecurrence.monthly) {
  //     final nextMonth = DateTime(
  //       bill.nextDueDate.year,
  //       bill.nextDueDate.month + 1,
  //       bill.nextDueDate.day,
  //     );
  //     bill.nextDueDate = nextMonth;
  //     bill.status = BillStatus.pending; // Reset to pending for next month
  //   } else if (bill.recurrence == BillRecurrence.yearly) {
  //     final nextYear = DateTime(
  //       bill.nextDueDate.year + 1,
  //       bill.nextDueDate.month,
  //       bill.nextDueDate.day,
  //     );
  //     bill.nextDueDate = nextYear;
  //     bill.status = BillStatus.pending; // Reset to pending for next year
  //   }
  //   // For one-time bills, keep status as paid

  //   await isar.writeTxn(() async {
  //     await isar.bills.put(bill);
  //   });
  // }

  Future<void> markAsPaid(int id) async {
    final isar = IsarService.db;
    final bill = await getById(id);
    if (bill == null) return;

    // Record the payment
    bill.lastPaidAt = DateTime.now();

    if (bill.recurrence == BillRecurrence.oneTime) {
      // For one-time bills, just mark as paid
      bill.status = BillStatus.paid;
    } else {
      // For recurring bills, calculate next due date and keep as pending
      if (bill.recurrence == BillRecurrence.monthly) {
        bill.nextDueDate = DateTime(
          bill.nextDueDate.year,
          bill.nextDueDate.month + 1,
          bill.nextDueDate.day,
        );
      } else if (bill.recurrence == BillRecurrence.yearly) {
        bill.nextDueDate = DateTime(
          bill.nextDueDate.year + 1,
          bill.nextDueDate.month,
          bill.nextDueDate.day,
        );
      }
      bill.status = BillStatus.pending;
    }

    await isar.writeTxn(() async {
      await isar.bills.put(bill);
    });
  }

  Future<void> delete(int id) async {
    final isar = IsarService.db;
    await isar.writeTxn(() async {
      await isar.bills.delete(id);
    });
  }
}
