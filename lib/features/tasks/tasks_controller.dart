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

  List<TaskItem> get todayTasks {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final tomorrow = today.add(const Duration(days: 1));

    return tasks
        .where(
          (t) =>
              !t.isCompleted &&
              t.dueDate != null &&
              t.dueDate!.isAfter(today.subtract(const Duration(seconds: 1))) &&
              t.dueDate!.isBefore(tomorrow),
        )
        .toList()
      ..sort(
        (a, b) =>
            _priorityValue(b.priority).compareTo(_priorityValue(a.priority)),
      );
  }

  List<TaskItem> get upcomingTasks {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    return tasks
        .where(
          (t) =>
              !t.isCompleted && t.dueDate != null && t.dueDate!.isAfter(today),
        )
        .toList()
      ..sort((a, b) => a.dueDate!.compareTo(b.dueDate!));
  }

  List<TaskItem> get completedTasks {
    return tasks.where((t) => t.isCompleted).toList()..sort(
      (a, b) => (b.completedAt ?? DateTime(2000)).compareTo(
        a.completedAt ?? DateTime(2000),
      ),
    );
  }

  List<TaskItem> get overdueTasks {
    final now = DateTime.now();
    return tasks
        .where(
          (t) =>
              !t.isCompleted && t.dueDate != null && t.dueDate!.isBefore(now),
        )
        .toList()
      ..sort((a, b) => a.dueDate!.compareTo(b.dueDate!));
  }

  int _priorityValue(TaskPriority priority) {
    switch (priority) {
      case TaskPriority.high:
        return 3;
      case TaskPriority.medium:
        return 2;
      case TaskPriority.low:
        return 1;
    }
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
