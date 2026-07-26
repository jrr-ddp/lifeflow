import 'package:isar_community/isar.dart';

part 'service_record.g.dart';

@Collection(accessor: 'serviceRecords')
class ServiceRecord {
  Id id = Isar.autoIncrement;

  @Index(unique: true, replace: true)
  @Name('u')
  late String uid;

  /// 🔧 changed from Id to int (references Asset.id)
  @Index()
  @Name('ai')
  late int assetId;

  @Index()
  @Name('st')
  late String serviceType;

  @Name('ld')
  late DateTime lastServiceDate;

  @Name('i')
  late int intervalDays;

  @Index()
  @Name('nd')
  DateTime? nextDueDate;

  @Index()
  @Name('ra')
  DateTime? remindAt;

  @Name('c')
  double? cost;

  @Name('cur')
  String? currency;

  @Name('n')
  String? notes;

  @Index()
  @Name('acid')
  int? accountId;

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
