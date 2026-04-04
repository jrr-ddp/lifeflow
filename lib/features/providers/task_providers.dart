import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/models/task_item.dart';
import '../../data/repositories/task_repository.dart';

// Re-export controllers and extensions — must be before declarations
export '../tasks/tasks_controller.dart'
    show tasksProvider, TasksController, TasksState, TaskFilterState;

// ── Repository provider ───────────────────────────────────────────────────────

final taskRepositoryProvider = Provider<TaskRepository>((ref) {
  return TaskRepository();
});

// ── All tasks (loaded once, refreshable) ─────────────────────────────────────

final allTasksProvider = FutureProvider<List<TaskItem>>((ref) async {
  return ref.watch(taskRepositoryProvider).getAll();
});

// ── Today's tasks ─────────────────────────────────────────────────────────────

final todayTasksProvider = Provider<List<TaskItem>>((ref) {
  final tasksAsync = ref.watch(allTasksProvider);
  return tasksAsync.when(
    data: (tasks) {
      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);
      final tomorrow = today.add(const Duration(days: 1));
      return tasks
          .where(
            (t) =>
                !t.isCompleted &&
                t.dueDate != null &&
                !t.dueDate!.isBefore(today) &&
                t.dueDate!.isBefore(tomorrow),
          )
          .toList()
        ..sort(
          (a, b) => (a.dueDate ?? DateTime(2100)).compareTo(
            b.dueDate ?? DateTime(2100),
          ),
        );
    },
    loading: () => [],
    error: (e, s) => [],
  );
});

// ── Completed tasks ───────────────────────────────────────────────────────────

final completedTasksProvider = Provider<List<TaskItem>>((ref) {
  final tasksAsync = ref.watch(allTasksProvider);
  return tasksAsync.when(
    data: (tasks) => tasks.where((t) => t.isCompleted).toList()
      ..sort(
        (a, b) => (b.completedAt ?? DateTime(2000)).compareTo(
          a.completedAt ?? DateTime(2000),
        ),
      ),
    loading: () => [],
    error: (e, s) => [],
  );
});

// ── Task stats ────────────────────────────────────────────────────────────────

class TaskStats {
  final int total;
  final int completed;
  final int overdue;
  final int today;
  final int upcoming;

  const TaskStats({
    required this.total,
    required this.completed,
    required this.overdue,
    required this.today,
    required this.upcoming,
  });

  double get completionRate => total == 0 ? 0 : completed / total;
}

final taskStatsProvider = Provider<TaskStats>((ref) {
  final tasksAsync = ref.watch(allTasksProvider);
  return tasksAsync.when(
    data: (tasks) {
      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);
      final tomorrow = today.add(const Duration(days: 1));

      return TaskStats(
        total: tasks.length,
        completed: tasks.where((t) => t.isCompleted).length,
        overdue: tasks
            .where(
              (t) =>
                  !t.isCompleted &&
                  !t.isReminderOnly &&
                  t.dueDate != null &&
                  t.dueDate!.isBefore(today),
            )
            .length,
        today: tasks
            .where(
              (t) =>
                  !t.isCompleted &&
                  t.dueDate != null &&
                  !t.dueDate!.isBefore(today) &&
                  t.dueDate!.isBefore(tomorrow),
            )
            .length,
        upcoming: tasks
            .where(
              (t) =>
                  !t.isCompleted &&
                  t.dueDate != null &&
                  !t.dueDate!.isBefore(tomorrow),
            )
            .length,
      );
    },
    loading: () => const TaskStats(
      total: 0,
      completed: 0,
      overdue: 0,
      today: 0,
      upcoming: 0,
    ),
    error: (e, s) => const TaskStats(
      total: 0,
      completed: 0,
      overdue: 0,
      today: 0,
      upcoming: 0,
    ),
  );
});
