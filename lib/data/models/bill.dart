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
