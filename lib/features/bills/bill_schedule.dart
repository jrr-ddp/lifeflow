import '../../data/models/bill.dart';

/// Pure date math for recurring bill schedules. Kept free of Isar / IO so it
/// can be unit-tested directly (see test/unit/bill_schedule_test.dart).

/// Number of months in one billing cycle of [recurrence] (0 for one-time).
///
/// This is the *interval*, not an inclusive month count: paid in June with the
/// next payment wanted in September is [BillRecurrence.everyThreeMonths] (3),
/// because June → September is three steps. `everyFourMonths` from June lands
/// on October.
int recurrenceMonths(BillRecurrence recurrence) {
  switch (recurrence) {
    case BillRecurrence.oneTime:
      return 0;
    case BillRecurrence.monthly:
      return 1;
    case BillRecurrence.everyTwoMonths:
      return 2;
    case BillRecurrence.everyThreeMonths:
      return 3;
    case BillRecurrence.everyFourMonths:
      return 4;
    case BillRecurrence.everySixMonths:
      return 6;
    case BillRecurrence.yearly:
      return 12;
  }
}

/// Adds [months] (may be negative) to [date], clamping the day to the last
/// valid day of the resulting month so a bill due on the 29th–31st doesn't
/// skip a month (e.g. Jan 31 + 1 month → Feb 28, not Mar 3). Time-of-day is
/// preserved.
DateTime addMonthsClamped(DateTime date, int months) {
  final rawMonth = date.month - 1 + months; // 0-indexed month count
  final targetYear = date.year + (rawMonth / 12).floor();
  final targetMonth = rawMonth % 12 + 1; // Dart % keeps this in 1..12
  final lastDay = DateTime(targetYear, targetMonth + 1, 0).day;
  return DateTime(
    targetYear,
    targetMonth,
    date.day.clamp(1, lastDay),
    date.hour,
    date.minute,
    date.second,
    date.millisecond,
    date.microsecond,
  );
}

/// The next due date for a recurring bill, advanced one cycle from its
/// [scheduledDueDate] (fixed calendar cadence — a late or early payment does
/// not shift the schedule). One-time bills have no next date, so their own
/// due date is returned unchanged.
DateTime nextBillDueDate(DateTime scheduledDueDate, BillRecurrence recurrence) {
  return addMonthsClamped(scheduledDueDate, recurrenceMonths(recurrence));
}

/// How often a repeat happens in a year ("4 times a year"), so "Every 3
/// months" isn't mistaken for "every 4 months" when paying 4 cheques a year.
/// Null for one-time bills.
String? billTimesPerYear(BillRecurrence recurrence) {
  final months = recurrenceMonths(recurrence);
  if (months == 0) return null;
  final times = 12 ~/ months;
  return switch (times) {
    1 => 'once a year',
    2 => 'twice a year',
    _ => '$times times a year',
  };
}

/// The next [count] due dates after [dueDate] (empty for one-time bills).
List<DateTime> upcomingBillDueDates(
  DateTime dueDate,
  BillRecurrence recurrence, {
  int count = 3,
}) {
  final months = recurrenceMonths(recurrence);
  if (months == 0) return const [];
  return [
    for (var i = 1; i <= count; i++) addMonthsClamped(dueDate, months * i),
  ];
}

/// Most payments kept per bill (about 8 years of monthly payments).
const maxBillPayments = 100;

/// A bill's payments, newest first. Bills paid before payment history
/// existed (before 1.3) only remember `lastPaidAt`; that one payment is
/// shown for the due date just before the current one.
List<BillPayment> billPaymentHistory(Bill bill) {
  if (bill.payments.isNotEmpty) {
    final list = [...bill.payments];
    list.sort(
      (a, b) =>
          (b.paidAt ?? DateTime(2000)).compareTo(a.paidAt ?? DateTime(2000)),
    );
    return list;
  }
  final last = bill.lastPaidAt;
  // A paid one-time bill without a paid date (some old backups) still
  // shows once in the Paid tab.
  if (last == null && bill.status != BillStatus.paid) return const [];
  final oneTime = bill.recurrence == BillRecurrence.oneTime;
  return [
    BillPayment(
      dueDate: oneTime
          ? bill.dueDate
          : previousBillDueDate(bill.nextDueDate, bill.recurrence),
      paidAt: last,
      amount: bill.amount,
    ),
  ];
}

/// One row per payment for the Paid tab: a copy of the bill showing that
/// payment's due date, paid date and amount. The copy keeps the bill's id,
/// so tapping it opens the real bill.
List<Bill> billPaymentRows(Iterable<Bill> bills) {
  final rows = <Bill>[];
  for (final bill in bills) {
    for (final p in billPaymentHistory(bill)) {
      final due = p.dueDate ?? bill.nextDueDate;
      rows.add(
        Bill()
          ..id = bill.id
          ..uid = bill.uid
          ..name = bill.name
          ..amount = p.amount ?? bill.amount
          ..currency = bill.currency
          ..categoryId = bill.categoryId
          ..accountId = bill.accountId
          ..dueDate = due
          ..nextDueDate = due
          ..recurrence = bill.recurrence
          ..status = BillStatus.paid
          ..lastPaidAt = p.paidAt
          ..createdAt = bill.createdAt
          ..updatedAt = bill.updatedAt,
      );
    }
  }
  rows.sort(
    (a, b) => (b.lastPaidAt ?? DateTime(2000)).compareTo(
      a.lastPaidAt ?? DateTime(2000),
    ),
  );
  return rows;
}

/// The previous due date for a recurring bill — one cycle back from
/// [currentDueDate]. Used to undo a "mark as paid".
DateTime previousBillDueDate(
  DateTime currentDueDate,
  BillRecurrence recurrence,
) {
  return addMonthsClamped(currentDueDate, -recurrenceMonths(recurrence));
}
