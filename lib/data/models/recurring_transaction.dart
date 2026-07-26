import 'package:isar_community/isar.dart';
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

  int? accountId;

  /// When true, each generated occurrence is created as pending (isPending=true)
  /// and the user must confirm it before it appears in totals.
  /// Use this for income/expenses that vary in date or amount (e.g. salary).
  bool requiresConfirmation = false;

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
