import 'package:isar/isar.dart';
import 'transaction.dart'; // Import to use TransactionType and TransactionScope

part 'recurring_transaction.g.dart';

@collection
class RecurringTransaction {
  Id id = Isar.autoIncrement;

  late String uid;
  late String title;
  late double amount;
  late String currency;
  late int categoryId;

  @enumerated
  late TransactionType type; // From transaction.dart

  @enumerated
  late TransactionScope scope; // From transaction.dart

  @enumerated
  late RecurringFrequency frequency;

  late DateTime startDate;
  DateTime? endDate; // null = infinite

  DateTime? lastGeneratedDate;
  DateTime? nextDueDate;

  late bool isActive; // Can be paused
  String? note;

  late DateTime createdAt;
  late DateTime updatedAt;
}

enum RecurringFrequency {
  daily,
  weekly,
  biWeekly, // Every 2 weeks
  monthly,
  quarterly, // Every 3 months
  semiAnnually, // Every 6 months
  yearly,
}
