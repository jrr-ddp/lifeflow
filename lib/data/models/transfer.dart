import 'package:isar_community/isar.dart';

part 'transfer.g.dart';

@Collection(accessor: 'transfers')
class Transfer {
  Id id = Isar.autoIncrement;

  @Index(unique: true, replace: true)
  @Name('u')
  late String uid;

  @Index()
  @Name('fa')
  late int fromAccountId;

  @Index()
  @Name('ta')
  late int toAccountId;

  @Name('a')
  late double amount;

  @Name('c')
  String currency = 'AED';

  @Index()
  @Name('d')
  late DateTime date;

  @Name('n')
  String? note;

  // Reserved for future multi-currency transfers
  @Name('er')
  double? exchangeRate;

  @Name('ra')
  double? receivedAmount;

  @Name('ca')
  late DateTime createdAt;
}
