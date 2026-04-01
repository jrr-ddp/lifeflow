import 'package:isar/isar.dart';
import 'package:uuid/uuid.dart';
import '../local/isar_service.dart';
import '../models/task_item.dart';
import '../../services/notifications/notification_service.dart';

class TaskRepository {
  final _uuid = const Uuid();

  Future<List<TaskItem>> getAll() async {
    final isar = IsarService.db;
    return await isar.taskItems.where().sortByDueDateDesc().findAll();
  }

  Future<List<TaskItem>> getToday() async {
    final isar = IsarService.db;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final tomorrow = today.add(const Duration(days: 1));

    return await isar.taskItems
        .filter()
        .isCompletedEqualTo(false)
        .dueDateBetween(today, tomorrow)
        .sortByPriority()
        .findAll();
  }

  Future<List<TaskItem>> getUpcoming() async {
    final isar = IsarService.db;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final tomorrow = today.add(const Duration(days: 1));

    return await isar.taskItems
        .filter()
        .isCompletedEqualTo(false)
        .dueDateIsNotNull()
        .dueDateGreaterThan(tomorrow)
        .sortByDueDateDesc()
        .findAll();
  }

  Future<List<TaskItem>> getOverdue() async {
    final isar = IsarService.db;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    return await isar.taskItems
        .filter()
        .isCompletedEqualTo(false)
        .dueDateIsNotNull()
        .dueDateLessThan(today)
        .sortByDueDateDesc()
        .findAll();
  }

  Future<List<TaskItem>> getPending() async {
    final isar = IsarService.db;
    return await isar.taskItems
        .filter()
        .isCompletedEqualTo(false)
        .sortByDueDateDesc()
        .findAll();
  }

  Future<List<TaskItem>> getCompleted() async {
    final isar = IsarService.db;
    return await isar.taskItems
        .filter()
        .isCompletedEqualTo(true)
        .sortByCompletedAtDesc()
        .findAll();
  }

  Future<TaskItem?> getById(int id) async {
    final isar = IsarService.db;
    return await isar.taskItems.get(id);
  }

  Future<TaskItem> create(TaskItem task, {bool isRestore = false}) async {
    final isar = IsarService.db;
    task.uid = _uuid.v4();
    task.createdAt = DateTime.now();
    task.updatedAt = DateTime.now();

    if (!isRestore) {
      task.isCompleted = false;
    }

    await isar.writeTxn(() async {
      await isar.taskItems.put(task);
    });

    // Schedule reminder(s) — service filters out any past times internally
    if (task.dueDate != null && !task.isCompleted) {
      await NotificationService.instance.scheduleTaskReminders(task);
    }

    return task;
  }

  Future<TaskItem> update(TaskItem task) async {
    final isar = IsarService.db;
    task.updatedAt = DateTime.now();

    await isar.writeTxn(() async {
      await isar.taskItems.put(task);
    });

    // Cancel old then reschedule — service filters out past times internally
    await NotificationService.instance.cancelTaskNotifications(task.id);
    if (task.dueDate != null && !task.isCompleted) {
      await NotificationService.instance.scheduleTaskReminders(task);
    }

    return task;
  }

  Future<void> toggleComplete(int id) async {
    final task = await getById(id);
    if (task == null) return;

    task.isCompleted = !task.isCompleted;
    task.completedAt = task.isCompleted ? DateTime.now() : null;
    task.updatedAt = DateTime.now();

    final isar = IsarService.db;
    await isar.writeTxn(() async {
      await isar.taskItems.put(task);
    });

    await NotificationService.instance.cancelTaskNotifications(id);

    if (!task.isCompleted && task.dueDate != null) {
      await NotificationService.instance.scheduleTaskReminders(task);
    }

    // Auto-create next occurrence for recurring tasks
    if (task.isCompleted && task.isRecurring && task.dueDate != null) {
      await _createNextRecurrence(task);
    }
  }

  Future<void> delete(int id) async {
    final isar = IsarService.db;
    await isar.writeTxn(() async {
      await isar.taskItems.delete(id);
    });
    await NotificationService.instance.cancelTaskNotifications(id);
  }

  // ── Recurring helpers ───────────────────────────────────────────────────────

  Future<void> _createNextRecurrence(TaskItem completed) async {
    final nextDueDate = _nextDueDate(
      completed.dueDate!,
      completed.recurrenceType,
      completed.recurrenceInterval,
    );
    if (nextDueDate == null) return;

    final next = TaskItem()
      ..title = completed.title
      ..description = completed.description
      ..priority = completed.priority
      ..taskType = completed.taskType
      ..isReminderOnly = completed.isReminderOnly
      ..isRecurring = completed.isRecurring
      ..recurrenceType = completed.recurrenceType
      ..recurrenceInterval = completed.recurrenceInterval
      ..dueDate = nextDueDate
      ..reminderTimes = _shiftReminderTimes(
        completed.reminderTimes,
        completed.dueDate!,
        nextDueDate,
      )
      ..subTasks = completed.subTasks
          .map(
            (s) => SubTask()
              ..uid = _uuid.v4()
              ..title = s.title,
          )
          .toList();

    await create(next);
  }

  DateTime? _nextDueDate(
    DateTime from,
    RecurrenceType type,
    int interval,
  ) {
    final safeInterval = interval.clamp(1, 365);
    DateTime next;
    switch (type) {
      case RecurrenceType.daily:
        next = from.add(Duration(days: safeInterval));
        break;
      case RecurrenceType.weekly:
        next = from.add(Duration(days: 7 * safeInterval));
        break;
      case RecurrenceType.biweekly:
        // biweekly = every 2 weeks; interval is a multiplier on top of that
        next = from.add(Duration(days: 14 * safeInterval));
        break;
      case RecurrenceType.monthly:
        // Compute target month/year with proper year rollover
        final rawMonth = from.month + safeInterval;
        final targetYear = from.year + (rawMonth - 1) ~/ 12;
        final targetMonth = ((rawMonth - 1) % 12) + 1;
        // Clamp day to the last valid day in the target month
        final maxDay = DateTime(targetYear, targetMonth + 1, 0).day;
        next = DateTime(targetYear, targetMonth, from.day.clamp(1, maxDay));
        break;
      case RecurrenceType.yearly:
        // Handle Feb 29 → Feb 28 in non-leap years
        final targetYear = from.year + safeInterval;
        final maxDay = DateTime(targetYear, from.month + 1, 0).day;
        next = DateTime(targetYear, from.month, from.day.clamp(1, maxDay));
        break;
    }
    // Guard: never create more than 2 years into the future
    final cap = DateTime.now().add(const Duration(days: 730));
    if (next.isAfter(cap)) return null;
    return next;
  }

  /// Shift stored reminder DateTimes from oldDue → newDue keeping the same offsets.
  List<DateTime> _shiftReminderTimes(
    List<DateTime> original,
    DateTime oldDue,
    DateTime newDue,
  ) {
    return original.map((r) {
      final offset = oldDue.difference(r);
      final shifted = newDue.subtract(offset);
      return DateTime(shifted.year, shifted.month, shifted.day, 9, 0);
    }).toList();
  }
}
