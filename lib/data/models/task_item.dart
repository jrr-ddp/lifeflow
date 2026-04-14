import 'package:isar/isar.dart';

part 'task_item.g.dart';

enum TaskPriority { low, medium, high, urgent }

enum TaskType {
  personal,
  work,
  shopping,
  health,
  birthday,
  appointment,
  financial,
  custom,
}

enum RecurrenceType { daily, weekly, biweekly, monthly, yearly }

/// How strongly the notification should interrupt the user.
/// light  → quiet banner in shade + brief sound
/// medium → heads-up (peek) banner + sound
/// strong → full-screen alert + alarm/ringtone sound
enum NotificationIntensity { light, medium, strong }

@embedded
class SubTask {
  String uid = '';
  String title = '';
  bool isCompleted = false;
}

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

  /// Task category type (personal, work, birthday, etc.)
  @enumerated
  @Name('typ')
  TaskType taskType = TaskType.personal;

  /// If true: just notify, no completion tracking needed
  @Name('iro')
  bool isReminderOnly = false;

  /// Multiple scheduled reminder DateTimes (absolute timestamps)
  @Name('rts')
  List<DateTime> reminderTimes = [];

  /// Recurring task support
  @Name('ir')
  bool isRecurring = false;

  @enumerated
  @Name('rct')
  RecurrenceType recurrenceType = RecurrenceType.weekly;

  /// Every N units (e.g. every 2 weeks → interval=2, type=weekly)
  @Name('rci')
  int recurrenceInterval = 1;

  /// Optional date after which no new occurrences are created.
  @Name('red')
  DateTime? recurrenceEndDate;

  /// Optional cap on total occurrences (null = unlimited).
  @Name('rmo')
  int? recurrenceMaxOccurrences;

  /// How many times this series has spawned a next occurrence so far.
  @Name('rco')
  int recurrenceCount = 0;

  /// Days of week for multi-day weekly recurrence (Dart weekday: 1=Mon…7=Sun).
  /// Empty list = use only the due date's day of week (standard single-day weekly).
  @Name('rcd')
  List<int> recurrenceDays = [];

  /// Sub-tasks embedded list
  @Name('st')
  List<SubTask> subTasks = [];

  @Index()
  @Name('c')
  late bool isCompleted;

  /// True when the user chose to skip this occurrence (recurring tasks).
  /// isCompleted is also set to true so the task leaves the active list.
  @Name('sk')
  bool isSkipped = false;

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

  /// How loudly/intrusively the reminder fires
  @enumerated
  @Name('nint')
  NotificationIntensity notificationIntensity = NotificationIntensity.medium;

  @Index()
  @Name('cr')
  late DateTime createdAt;

  @Index()
  @Name('ua')
  late DateTime updatedAt;
}
