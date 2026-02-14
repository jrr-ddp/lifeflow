import 'package:isar/isar.dart';

part 'task_item.g.dart';

enum TaskPriority { low, medium, high }

@Collection(accessor: 'taskItems')
class TaskItem {
  Id id = Isar.autoIncrement;

  @Index(unique: true, replace: true)
  @Name('u')
  late String uid;

  @Name('t')
  late String title;

  @Name('d')
  String? description;

  @Index()
  @Name('dd')
  DateTime? dueDate;

  @enumerated
  @Index()
  @Name('p')
  late TaskPriority priority;

  @Index()
  @Name('c')
  late bool isCompleted;

  @Name('ca')
  DateTime? completedAt;

  @Index()
  @Name('ra')
  DateTime? remindAt;

  /// 🔧 changed from Id? to int?
  @Name('lt')
  int? linkedTransactionId;

  @Index()
  @Name('ni')
  int? notificationId;

  @Index()
  @Name('cr')
  late DateTime createdAt;

  @Index()
  @Name('ua')
  late DateTime updatedAt;
}
