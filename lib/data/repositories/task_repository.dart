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

    // Only set isCompleted to false if NOT from backup restore
    if (!isRestore) {
      task.isCompleted = false;
    }
    // If isRestore = true, we keep the isCompleted value from backup

    await isar.writeTxn(() async {
      await isar.taskItems.put(task);
    });

    // Schedule notification if task has due date
    if (task.dueDate != null &&
        !task.isCompleted &&
        task.dueDate!.isAfter(DateTime.now())) {
      await NotificationService.instance.scheduleTaskReminder(task);
    }

    return task;
  }

  Future<TaskItem> update(TaskItem task) async {
    final isar = IsarService.db;
    task.updatedAt = DateTime.now();

    await isar.writeTxn(() async {
      await isar.taskItems.put(task);
    });

    // Reschedule notification
    await NotificationService.instance.cancelNotification(task.id + 20000);
    if (task.dueDate != null &&
        !task.isCompleted &&
        task.dueDate!.isAfter(DateTime.now())) {
      await NotificationService.instance.scheduleTaskReminder(task);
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

    // Cancel/reschedule notification
    await NotificationService.instance.cancelNotification(id + 20000);
    if (!task.isCompleted &&
        task.dueDate != null &&
        task.dueDate!.isAfter(DateTime.now())) {
      await NotificationService.instance.scheduleTaskReminder(task);
    }
  }

  Future<void> delete(int id) async {
    final isar = IsarService.db;
    await isar.writeTxn(() async {
      await isar.taskItems.delete(id);
    });

    // Cancel notification
    await NotificationService.instance.cancelNotification(id + 20000);
  }
}
