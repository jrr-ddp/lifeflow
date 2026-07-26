import 'package:isar_community/isar.dart';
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

  Future<Bill> create(Bill bill, {bool isRestore = false}) async {
    final isar = IsarService.db;
    bill.uid = _uuid.v4();
    bill.createdAt = DateTime.now();
    bill.updatedAt = DateTime.now();

    // Only set nextDueDate if NOT from backup restore
    if (!isRestore) {
      bill.nextDueDate = bill.dueDate;
    }
    // If isRestore = true, we keep the nextDueDate from backup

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
      int monthsToAdd = 0;
      switch (bill.recurrence) {
        case BillRecurrence.monthly:
          monthsToAdd = 1;
          break;
        case BillRecurrence.everyTwoMonths:
          monthsToAdd = 2;
          break;
        case BillRecurrence.everyThreeMonths:
          monthsToAdd = 3;
          break;
        case BillRecurrence.everyFourMonths:
          monthsToAdd = 4;
          break;
        case BillRecurrence.everySixMonths:
          monthsToAdd = 6;
          break;
        case BillRecurrence.yearly:
          bill.nextDueDate = DateTime(
            bill.nextDueDate.year + 1,
            bill.nextDueDate.month,
            bill.nextDueDate.day,
          );
          break;
        case BillRecurrence.oneTime:
          break;
      }

      if (monthsToAdd > 0) {
        bill.nextDueDate = DateTime(
          bill.nextDueDate.year,
          bill.nextDueDate.month + monthsToAdd,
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
      int monthsToSubtract = 0;
      switch (bill.recurrence) {
        case BillRecurrence.monthly:
          monthsToSubtract = 1;
          break;
        case BillRecurrence.everyTwoMonths:
          monthsToSubtract = 2;
          break;
        case BillRecurrence.everyThreeMonths:
          monthsToSubtract = 3;
          break;
        case BillRecurrence.everyFourMonths:
          monthsToSubtract = 4;
          break;
        case BillRecurrence.everySixMonths:
          monthsToSubtract = 6;
          break;
        case BillRecurrence.yearly:
          bill.nextDueDate = DateTime(
            bill.nextDueDate.year - 1,
            bill.nextDueDate.month,
            bill.nextDueDate.day,
          );
          break;
        case BillRecurrence.oneTime:
          break;
      }

      if (monthsToSubtract > 0) {
        bill.nextDueDate = DateTime(
          bill.nextDueDate.year,
          bill.nextDueDate.month - monthsToSubtract,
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
