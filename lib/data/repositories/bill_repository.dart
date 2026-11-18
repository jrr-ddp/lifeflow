import 'package:isar_community/isar.dart';
import 'package:uuid/uuid.dart';
import '../local/isar_service.dart';
import '../models/bill.dart';
import '../../features/bills/bill_schedule.dart';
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

    // Record the payment, and which due date it was for.
    final now = DateTime.now();
    bill.lastPaidAt = now;
    bill.payments = [
      ...bill.payments,
      BillPayment(dueDate: bill.nextDueDate, paidAt: now, amount: bill.amount),
    ];
    if (bill.payments.length > maxBillPayments) {
      bill.payments = bill.payments.sublist(
        bill.payments.length - maxBillPayments,
      );
    }

    // Cancel current notification
    await NotificationService.instance.cancelNotification(id);

    if (bill.recurrence == BillRecurrence.oneTime) {
      // For one-time bills, just mark as paid
      bill.status = BillStatus.paid;
    } else {
      // For recurring bills, advance one cycle from the SCHEDULED due date
      // (fixed calendar cadence — a late/early payment doesn't shift the
      // schedule) and keep the bill pending for the next occurrence.
      bill.nextDueDate = nextBillDueDate(bill.nextDueDate, bill.recurrence);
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

    // Reset payment status and drop the latest payment from the history.
    bill.status = BillStatus.pending;
    if (bill.payments.isNotEmpty) {
      bill.payments = bill.payments.sublist(0, bill.payments.length - 1);
    }
    bill.lastPaidAt = bill.payments.isEmpty ? null : bill.payments.last.paidAt;

    // Restore the previous due date based on recurrence
    if (bill.recurrence == BillRecurrence.oneTime) {
      // For one-time bills, restore to original due date
      bill.nextDueDate = bill.dueDate;
    } else {
      // For recurring bills, step back one cycle from the current nextDueDate.
      bill.nextDueDate = previousBillDueDate(bill.nextDueDate, bill.recurrence);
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

  /// Takes back the payment made at [paidAt]. The latest payment is a full
  /// "mark as unpaid" (the bill goes back to that due date); an older one is
  /// only removed from the history, because later payments still stand.
  Future<void> removePayment(int id, DateTime? paidAt) async {
    final bill = await getById(id);
    if (bill == null) return;
    if (bill.payments.isEmpty) return markAsUnpaid(id); // pre-1.3 payment
    final index = bill.payments.lastIndexWhere((p) => p.paidAt == paidAt);
    if (index < 0) return;
    if (index == bill.payments.length - 1) return markAsUnpaid(id);

    bill.payments = [...bill.payments]..removeAt(index);
    bill.updatedAt = DateTime.now();
    final isar = IsarService.db;
    await isar.writeTxn(() async {
      await isar.bills.put(bill);
    });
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
