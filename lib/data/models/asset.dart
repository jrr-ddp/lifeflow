import 'package:isar_community/isar.dart';

part 'asset.g.dart';

enum AssetGroup { home, office, vehicle, other }

@Collection(accessor: 'assets')
class Asset {
  Id id = Isar.autoIncrement;

  @Index(unique: true, replace: true)
  @Name('u')
  late String uid;

  @Index()
  @Name('n')
  late String name;

  @enumerated
  @Index()
  @Name('g')
  late AssetGroup group;

  @Index()
  @Name('ca')
  late DateTime createdAt;

  @Index()
  @Name('ua')
  late DateTime updatedAt;
}
