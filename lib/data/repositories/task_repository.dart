import 'package:isar/isar.dart';
import 'package:uuid/uuid.dart';
import '../local/isar_service.dart';
import '../models/task_item.dart';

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

  Future<void> create(TaskItem task) async {
    final isar = IsarService.db;
    task.uid = _uuid.v4();
    task.createdAt = DateTime.now();
    task.updatedAt = DateTime.now();
    task.isCompleted = false;

    await isar.writeTxn(() async {
      await isar.taskItems.put(task);
    });
  }

  Future<void> update(TaskItem task) async {
    final isar = IsarService.db;
    task.updatedAt = DateTime.now();

    await isar.writeTxn(() async {
      await isar.taskItems.put(task);
    });
  }

  Future<void> toggleComplete(int id) async {
    final task = await getById(id);
    if (task == null) return;

    task.isCompleted = !task.isCompleted;
    task.completedAt = task.isCompleted ? DateTime.now() : null;
    await update(task);
  }

  Future<void> delete(int id) async {
    final isar = IsarService.db;
    await isar.writeTxn(() async {
      await isar.taskItems.delete(id);
    });
  }
}
