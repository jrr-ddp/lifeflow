import 'package:isar_community/isar.dart';

part 'transaction.g.dart';

enum TransactionType { expense, income }

enum TransactionScope { personal, business }

@embedded
class CategorySplit {
  late int categoryId;

  late double amount;
}

@Collection(accessor: 'transactions')
class Transaction {
  Id id = Isar.autoIncrement;

  @Index(unique: true, replace: true)
  @Name('u')
  late String uid;

  @enumerated
  @Index()
  @Name('t')
  late TransactionType type;

  @Index()
  @Name('d')
  late DateTime date;

  @Name('a')
  late double amount;

  @Name('c')
  late String currency;

  @Index()
  @Name('ci')
  late int categoryId;

  /// Optional per-category amount breakdown. When non-null and non-empty,
  /// this transaction is split across multiple categories and `categoryId`
  /// holds the primary (first) split's category for backward compatibility
  /// with code that only understands a single category per transaction.
  @Name('cs')
  List<CategorySplit>? categorySplits;

  @Index()
  @Name('isp')
  // late bool isPersonal; // true = personal, false = business
  bool isPersonal = true;
  @enumerated
  @Index()
  @Name('s')
  late TransactionScope scope;

  @Name('n')
  String? note;

  /// 🔧 changed from Id? to int?
  @Name('lt')
  int? linkedTaskId;

  @Index()
  @Name('ca')
  late DateTime createdAt;

  @Index()
  @Name('ua')
  late DateTime updatedAt;

  /// true = auto-generated but not yet confirmed by user
  @Name('ip')
  bool isPending = false;

  /// ID of the RecurringTransaction that spawned this entry (nullable)
  @Name('rid')
  int? recurringTransactionId;

  /// ID of the Account this transaction belongs to.
  /// Nullable for backward compatibility with transactions created before
  /// the account system was introduced.
  @Index()
  @Name('aid')
  int? accountId;
}
