import 'package:isar_community/isar.dart';

part 'account.g.dart';

enum AccountType { bankAccount, savings, creditCard, cash, wallet }

@Collection(accessor: 'accounts')
class Account {
  Id id = Isar.autoIncrement;

  @Index(unique: true, replace: true)
  @Name('u')
  late String uid;

  @Index()
  @Name('n')
  late String name;

  @enumerated
  @Index()
  @Name('t')
  AccountType type = AccountType.bankAccount;

  @Name('cur')
  String currency = 'AED';

  @Name('ib')
  double initialBalance = 0;

  // Credit card specific — null for non-card account types
  @Name('cl')
  double? creditLimit;

  @Name('scd')
  int? statementClosingDay;

  @Name('pdd')
  int? paymentDueDay;

  /// Credit cards: true when the user turned off the statement / due-date
  /// payment reminders. Stored as "off" so existing cards start with
  /// reminders on.
  @Name('crx')
  bool cardRemindersOff = false;

  @Name('arc')
  bool isArchived = false;

  @Name('arcat')
  DateTime? archivedAt;

  @Name('col')
  int color = 0xFF2196F3;

  @Name('ik')
  String iconKey = 'bank';

  @Name('no')
  String? notes;

  /// Optional last 4 digits of the card / account number, shown masked on
  /// the account card (•••• 4821). Only these digits are ever stored —
  /// never the full number.
  @Name('l4')
  String? lastDigits;

  @Name('ca')
  late DateTime createdAt;

  @Name('ua')
  late DateTime updatedAt;
}
