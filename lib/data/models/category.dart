import 'package:isar_community/isar.dart';

part 'category.g.dart';

@collection
class Category {
  Id id = Isar.autoIncrement;

  late String name;
  late String
  iconKey; // Material icon key (e.g., 'fastfood', 'local_gas_station')

  @enumerated
  late CategoryType type; // Money, Bills, etc.

  late bool isCustom; // True if user-created, false if default
  late bool isFavorite;

  int? colorValue; // Optional: Store color as int (Color.value)

  late DateTime createdAt;
  late DateTime updatedAt;
}

enum CategoryType { money, bills, tasks, services }
