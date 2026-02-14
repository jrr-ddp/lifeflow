import 'package:isar/isar.dart';

part 'category.g.dart';

enum CategoryType { money, bill, service }

@Collection(accessor: 'categories')
class Category {
  Id id = Isar.autoIncrement;

  @Index()
  @Name('n')
  late String name;

  @enumerated
  @Index()
  @Name('t')
  late CategoryType type;

  /// Map this key to your chosen icon set
  @Name('i')
  String? iconKey;

  @Index()
  @Name('d')
  late bool isDefault;
}
