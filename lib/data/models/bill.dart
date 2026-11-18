import 'package:isar_community/isar.dart';

part 'bill.g.dart';

enum BillRecurrence {
  oneTime,
  monthly,
  everyTwoMonths,
  everyThreeMonths,
  everyFourMonths,
  everySixMonths,
  yearly,
}

enum BillStatus { pending, paid, overdue }

@Collection(accessor: 'bills')
class Bill {
  Id id = Isar.autoIncrement;

  @Index(unique: true, replace: true)
  @Name('u')
  late String uid;

  @Name('n')
  late String name;

  @Name('a')
  late double amount;

  @Name('c')
  late String currency;

  @Index()
  @Name('ci')
  late int categoryId;

  /// Original due date (for one-time bills)
  @Name('dd')
  late DateTime dueDate;

  @enumerated
  @Name('r')
  late BillRecurrence recurrence;

  @enumerated
  @Index()
  @Name('s')
  late BillStatus status;

  /// For recurring bills: store computed next due date (used for dashboard)
  @Index()
  @Name('nd')
  late DateTime nextDueDate;

  /// If user wants a reminder; can be null
  @Index()
  @Name('ra')
  DateTime? remindAt;

  @Name('lp')
  DateTime? lastPaidAt;

  /// Every "Mark as paid", oldest first: which due date was paid, when, and
  /// how much. Recurring bills move on to their next date after paying, so
  /// this is the only record of earlier payments (Paid tab, bill details).
  /// Bills saved before 1.3 have an empty list; see `billPaymentHistory`.
  @Name('ph')
  List<BillPayment> payments = [];

  /// Account this bill is paid from (optional)
  @Index()
  @Name('aid')
  int? accountId;

  /// Notification id used by flutter_local_notifications
  @Index()
  @Name('ni')
  int? notificationId;

  @Index()
  @Name('ca')
  late DateTime createdAt;

  @Index()
  @Name('ua')
  late DateTime updatedAt;
}

/// One payment of a bill.
@embedded
class BillPayment {
  BillPayment({this.dueDate, this.paidAt, this.amount});

  /// The due date this payment was for (e.g. the 10 Sep rent cheque).
  @Name('d')
  DateTime? dueDate;

  /// When it was marked as paid.
  @Name('p')
  DateTime? paidAt;

  @Name('a')
  double? amount;
}
