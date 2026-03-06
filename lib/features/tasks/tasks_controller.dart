import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/repositories/task_repository.dart';
import '../../data/models/task_item.dart';

class TasksState {
  final List<TaskItem> tasks;
  final bool isLoading;
  final String? error;

  TasksState({this.tasks = const [], this.isLoading = false, this.error});

  TasksState copyWith({List<TaskItem>? tasks, bool? isLoading, String? error}) {
    return TasksState(
      tasks: tasks ?? this.tasks,
      isLoading: isLoading ?? this.isLoading,
      error: error,
    );
  }

  // Get today's tasks (due today, not completed)
  List<TaskItem> get todayTasks {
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
  }

  // Get upcoming tasks (future dates after today, not completed)
  List<TaskItem> get upcomingTasks {
    final now = DateTime.now();
    final tomorrow = DateTime(
      now.year,
      now.month,
      now.day,
    ).add(const Duration(days: 1));

    return tasks
        .where(
          (t) =>
              !t.isCompleted &&
              t.dueDate != null &&
              !t.dueDate!.isBefore(tomorrow),
        )
        .toList()
      ..sort(
        (a, b) => (a.dueDate ?? DateTime(2100)).compareTo(
          b.dueDate ?? DateTime(2100),
        ),
      );
  }

  // Get overdue tasks (past due dates, not completed)
  List<TaskItem> get overdueTasks {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    return tasks
        .where(
          (t) =>
              !t.isCompleted && t.dueDate != null && t.dueDate!.isBefore(today),
        )
        .toList()
      ..sort(
        (a, b) => (a.dueDate ?? DateTime(2100)).compareTo(
          b.dueDate ?? DateTime(2100),
        ),
      );
  }

  // Get completed tasks (regardless of date)
  List<TaskItem> get completedTasks {
    return tasks.where((t) => t.isCompleted).toList()..sort(
      (a, b) => (b.completedAt ?? DateTime(2000)).compareTo(
        a.completedAt ?? DateTime(2000),
      ),
    );
  }

  // Get tasks without due date (not completed)
  List<TaskItem> get noDateTasks {
    final now = DateTime.now();
    return tasks
        .where(
          (task) => !task.isCompleted && task.dueDate == null,
        ) // ✅ Tasks with no due date
        .toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt)); // Most recent first
  }
}

class TasksController extends StateNotifier<TasksState> {
  TasksController() : super(TasksState());

  final _taskRepo = TaskRepository();

  Future<void> loadData() async {
    state = state.copyWith(isLoading: true, error: null);

    try {
      final tasks = await _taskRepo.getAll();
      state = state.copyWith(tasks: tasks, isLoading: false);
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }

  Future<void> toggleComplete(int id) async {
    try {
      await _taskRepo.toggleComplete(id);
      await loadData();
    } catch (e) {
      state = state.copyWith(error: e.toString());
    }
  }

  Future<void> deleteTask(int id) async {
    try {
      await _taskRepo.delete(id);
      await loadData();
    } catch (e) {
      state = state.copyWith(error: e.toString());
    }
  }
}

final tasksProvider = StateNotifierProvider<TasksController, TasksState>(
  (ref) => TasksController(),
);
