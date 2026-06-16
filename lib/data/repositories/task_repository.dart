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
    if (!task.isCompleted) task.isSkipped = false;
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

  /// Skips this occurrence of a recurring task.
  /// The task is marked complete (leaves active list) with isSkipped=true,
  /// and the next recurrence is generated exactly as if it were completed.
  Future<void> skipTask(int id) async {
    final task = await getById(id);
    if (task == null) return;

    task.isCompleted = true;
    task.isSkipped = true;
    task.completedAt = DateTime.now();
    task.updatedAt = DateTime.now();

    final isar = IsarService.db;
    await isar.writeTxn(() async {
      await isar.taskItems.put(task);
    });

    await NotificationService.instance.cancelTaskNotifications(id);

    // Still generate next occurrence even when skipped
    if (task.isRecurring && task.dueDate != null) {
      await _createNextRecurrence(task);
    }
  }

  /// Moves this occurrence to [newDate] without marking it complete.
  /// The series continues normally once the rescheduled task is done.
  Future<void> rescheduleTask(int id, DateTime newDate) async {
    final task = await getById(id);
    if (task == null) return;

    final oldDue = task.dueDate;
    task.dueDate = newDate;
    task.updatedAt = DateTime.now();

    if (oldDue != null && task.reminderTimes.isNotEmpty) {
      task.reminderTimes = _shiftReminderTimes(
        task.reminderTimes,
        oldDue,
        newDate,
      );
    }

    final isar = IsarService.db;
    await isar.writeTxn(() async {
      await isar.taskItems.put(task);
    });

    await NotificationService.instance.cancelTaskNotifications(id);
    await NotificationService.instance.scheduleTaskReminders(task);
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
    // Check max-occurrences cap
    if (completed.recurrenceMaxOccurrences != null &&
        completed.recurrenceCount >= completed.recurrenceMaxOccurrences!) {
      return;
    }

    final nextDueDate = _nextDueDate(
      completed.dueDate!,
      completed.recurrenceType,
      completed.recurrenceInterval,
      completed.recurrenceDays,
    );
    if (nextDueDate == null) return;

    // Check end-date cap
    if (completed.recurrenceEndDate != null &&
        nextDueDate.isAfter(completed.recurrenceEndDate!)) {
      return;
    }

    final next = TaskItem()
      ..title = completed.title
      ..description = completed.description
      ..priority = completed.priority
      ..taskType = completed.taskType
      ..isReminderOnly = completed.isReminderOnly
      ..notificationIntensity = completed.notificationIntensity
      ..isRecurring = completed.isRecurring
      ..recurrenceType = completed.recurrenceType
      ..recurrenceInterval = completed.recurrenceInterval
      ..recurrenceEndDate = completed.recurrenceEndDate
      ..recurrenceMaxOccurrences = completed.recurrenceMaxOccurrences
      ..recurrenceCount = completed.recurrenceCount + 1
      ..recurrenceDays = List.from(completed.recurrenceDays)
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
    List<int> recurrenceDays,
  ) {
    final safeInterval = interval.clamp(1, 365);
    DateTime next;
    switch (type) {
      case RecurrenceType.daily:
        next = from.add(Duration(days: safeInterval));
        break;
      case RecurrenceType.weekly:
        if (recurrenceDays.length > 1) {
          // Multi-day weekly: advance to next selected weekday
          return _nextMultiDayDate(from, recurrenceDays);
        }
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

  /// Returns the next date whose weekday is in [days], starting the day after [from].
  /// [days] uses Dart weekday encoding: 1=Mon … 7=Sun.
  DateTime _nextMultiDayDate(DateTime from, List<int> days) {
    final sorted = [...days]..sort();
    // Check remaining days in the same week (after from.weekday)
    for (final d in sorted) {
      if (d > from.weekday) {
        return from.add(Duration(days: d - from.weekday));
      }
    }
    // Wrap: jump to the first selected day of next week
    final firstDay = sorted.first;
    return from.add(Duration(days: 7 - from.weekday + firstDay));
  }

  /// Shift stored reminder DateTimes from oldDue → newDue keeping the same
  /// day-offset AND exact time-of-day from the original reminder.
  List<DateTime> _shiftReminderTimes(
    List<DateTime> original,
    DateTime oldDue,
    DateTime newDue,
  ) {
    return original.map((r) {
      final offset = oldDue.difference(r);
      final shifted = newDue.subtract(offset);
      // Preserve the original reminder's hour:minute, only move the date.
      return DateTime(
        shifted.year,
        shifted.month,
        shifted.day,
        r.hour,
        r.minute,
      );
    }).toList();
  }
}
