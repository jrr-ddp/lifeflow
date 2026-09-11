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

/// The previous due date for a recurring bill — one cycle back from
/// [currentDueDate]. Used to undo a "mark as paid".
DateTime previousBillDueDate(
  DateTime currentDueDate,
  BillRecurrence recurrence,
) {
  return addMonthsClamped(currentDueDate, -recurrenceMonths(recurrence));
}
