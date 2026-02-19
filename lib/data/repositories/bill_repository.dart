import 'package:isar/isar.dart';
import 'package:uuid/uuid.dart';
import '../local/isar_service.dart';
import '../models/bill.dart';
import '../../services/notifications/notification_service.dart';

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

  Future<Bill> create(Bill bill) async {
    final isar = IsarService.db;
    bill.uid = _uuid.v4();
    bill.createdAt = DateTime.now();
    bill.updatedAt = DateTime.now();

    // Set initial nextDueDate
    bill.nextDueDate = bill.dueDate;

    await isar.writeTxn(() async {
      await isar.bills.put(bill);
    });

    // Schedule notification for new bill
    if (bill.status != BillStatus.paid &&
        bill.nextDueDate.isAfter(DateTime.now())) {
      await NotificationService.instance.scheduleBillReminder(bill);
    }

    return bill;
  }

  Future<Bill> update(Bill bill) async {
    final isar = IsarService.db;
    bill.updatedAt = DateTime.now();

    await isar.writeTxn(() async {
      await isar.bills.put(bill);
    });

    // Reschedule notification
    await NotificationService.instance.cancelNotification(bill.id);
    if (bill.status != BillStatus.paid &&
        bill.nextDueDate.isAfter(DateTime.now())) {
      await NotificationService.instance.scheduleBillReminder(bill);
    }

    return bill;
  }

  Future<void> markAsPaid(int id) async {
    final isar = IsarService.db;
    final bill = await getById(id);
    if (bill == null) return;

    // Record the payment
    bill.lastPaidAt = DateTime.now();

    // Cancel current notification
    await NotificationService.instance.cancelNotification(id);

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

      // Schedule notification for next occurrence
      if (bill.nextDueDate.isAfter(DateTime.now())) {
        await NotificationService.instance.scheduleBillReminder(bill);
      }
    }

    await isar.writeTxn(() async {
      await isar.bills.put(bill);
    });
  }

  Future<void> markAsUnpaid(int id) async {
    final isar = IsarService.db;
    final bill = await getById(id);
    if (bill == null) return;

    // Reset payment status
    bill.status = BillStatus.pending;
    bill.lastPaidAt = null;

    // Restore the previous due date based on recurrence
    if (bill.recurrence == BillRecurrence.oneTime) {
      // For one-time bills, restore to original due date
      bill.nextDueDate = bill.dueDate;
    } else {
      // For recurring bills, go back one cycle from current nextDueDate
      if (bill.recurrence == BillRecurrence.monthly) {
        bill.nextDueDate = DateTime(
          bill.nextDueDate.year,
          bill.nextDueDate.month - 1,
          bill.nextDueDate.day,
        );
      } else if (bill.recurrence == BillRecurrence.yearly) {
        bill.nextDueDate = DateTime(
          bill.nextDueDate.year - 1,
          bill.nextDueDate.month,
          bill.nextDueDate.day,
        );
      }
    }

    await isar.writeTxn(() async {
      await isar.bills.put(bill);
    });

    // Reschedule notification
    await NotificationService.instance.cancelNotification(id);
    if (bill.nextDueDate.isAfter(DateTime.now())) {
      await NotificationService.instance.scheduleBillReminder(bill);
    }
  }

  Future<void> delete(int id) async {
    final isar = IsarService.db;
    await isar.writeTxn(() async {
      await isar.bills.delete(id);
    });

    // Cancel notification
    await NotificationService.instance.cancelNotification(id);
  }
}
