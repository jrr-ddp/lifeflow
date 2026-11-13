import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/repositories/task_repository.dart';
import '../../data/models/task_item.dart';

// ── Filter State ─────────────────────────────────────────────────────────────

class TaskFilterState {
  final Set<TaskType> selectedTypes;
  final Set<TaskPriority> selectedPriorities;
  final bool remindersOnly;

  const TaskFilterState({
    this.selectedTypes = const {},
    this.selectedPriorities = const {},
    this.remindersOnly = false,
  });

  bool get isActive =>
      selectedTypes.isNotEmpty ||
      selectedPriorities.isNotEmpty ||
      remindersOnly;

  int get activeCount =>
      (selectedTypes.isNotEmpty ? 1 : 0) +
      (selectedPriorities.isNotEmpty ? 1 : 0) +
      (remindersOnly ? 1 : 0);

  bool matches(TaskItem task) {
    if (remindersOnly && !task.isReminderOnly) return false;
    if (selectedTypes.isNotEmpty && !selectedTypes.contains(task.taskType)) {
      return false;
    }
    if (selectedPriorities.isNotEmpty &&
        !selectedPriorities.contains(task.priority)) {
      return false;
    }
    return true;
  }

  TaskFilterState copyWith({
    Set<TaskType>? selectedTypes,
    Set<TaskPriority>? selectedPriorities,
    bool? remindersOnly,
  }) {
    return TaskFilterState(
      selectedTypes: selectedTypes ?? this.selectedTypes,
      selectedPriorities: selectedPriorities ?? this.selectedPriorities,
      remindersOnly: remindersOnly ?? this.remindersOnly,
    );
  }

  static const empty = TaskFilterState();
}

// ── Tasks State ───────────────────────────────────────────────────────────────

class TasksState {
  final List<TaskItem> tasks;
  final bool isLoading;
  final String? error;
  final TaskFilterState filter;

  TasksState({
    this.tasks = const [],
    this.isLoading = false,
    this.error,
    this.filter = TaskFilterState.empty,
  });

  TasksState copyWith({
    List<TaskItem>? tasks,
    bool? isLoading,
    String? error,
    TaskFilterState? filter,
  }) {
    return TasksState(
      tasks: tasks ?? this.tasks,
      isLoading: isLoading ?? this.isLoading,
      error: error,
      filter: filter ?? this.filter,
    );
  }

  // ── Filtered task lists ──────────────────────────────────────────────────

  List<TaskItem> _filtered(List<TaskItem> list) {
    if (!filter.isActive) return list;
    return list.where(filter.matches).toList();
  }

  List<TaskItem> get todayTasks {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final tomorrow = today.add(const Duration(days: 1));

    final raw = tasks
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
    return _filtered(raw);
  }

  List<TaskItem> get upcomingTasks {
    final tomorrow = DateTime.now().copyWith(
      hour: 0, minute: 0, second: 0, millisecond: 0, microsecond: 0,
    ).add(const Duration(days: 1));

    final raw = tasks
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
    return _filtered(raw);
  }

  // Overdue excludes reminder-only tasks (reminders don't become "overdue")
  List<TaskItem> get overdueTasks {
    final today = DateTime.now().copyWith(
      hour: 0, minute: 0, second: 0, millisecond: 0, microsecond: 0,
    );

    final raw = tasks
        .where(
          (t) =>
              !t.isCompleted &&
              !t.isReminderOnly &&
              t.dueDate != null &&
              t.dueDate!.isBefore(today),
        )
        .toList()
      ..sort(
        (a, b) => (a.dueDate ?? DateTime(2100)).compareTo(
          b.dueDate ?? DateTime(2100),
        ),
      );
    return _filtered(raw);
  }

  List<TaskItem> get completedTasks {
    final raw = tasks.where((t) => t.isCompleted).toList()
      ..sort(
        (a, b) => (b.completedAt ?? DateTime(2000)).compareTo(
          a.completedAt ?? DateTime(2000),
        ),
      );
    return _filtered(raw);
  }

  List<TaskItem> get noDateTasks {
    final raw = tasks
        .where((t) => !t.isCompleted && t.dueDate == null)
        .toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return _filtered(raw);
  }

  // Unfiltered counts for tab badges
  int get rawTodayCount {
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
        .length;
  }

  int get rawOverdueCount {
    final today = DateTime.now().copyWith(
      hour: 0, minute: 0, second: 0, millisecond: 0, microsecond: 0,
    );
    return tasks
        .where(
          (t) =>
              !t.isCompleted &&
              !t.isReminderOnly &&
              t.dueDate != null &&
              t.dueDate!.isBefore(today),
        )
        .length;
  }
}

// ── Controller ────────────────────────────────────────────────────────────────

class TasksController extends StateNotifier<TasksState> {
  TasksController({TaskRepository? taskRepo})
      : _taskRepo = taskRepo ?? TaskRepository(),
        super(TasksState());

  final TaskRepository _taskRepo;

  Future<void> loadData() async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      await _taskRepo.cleanupDuplicateTasks();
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

  Future<void> skipTask(int id) async {
    try {
      await _taskRepo.skipTask(id);
      await loadData();
    } catch (e) {
      state = state.copyWith(error: e.toString());
    }
  }

  Future<void> toggleSubTask(int taskId, String subtaskUid) async {
    try {
      final task = await _taskRepo.getById(taskId);
      if (task == null) return;
      for (final s in task.subTasks) {
        if (s.uid == subtaskUid) {
          s.isCompleted = !s.isCompleted;
          break;
        }
      }
      await _taskRepo.update(task);
      await loadData();
    } catch (e) {
      state = state.copyWith(error: e.toString());
    }
  }

  Future<void> completeOn(int id, DateTime day) async {
    try {
      await _taskRepo.completeOn(id, day);
      await loadData();
    } catch (e) {
      state = state.copyWith(error: e.toString());
    }
  }

  /// Skips every missed occurrence of an overdue recurring task; returns
  /// how many were skipped.
  Future<int> catchUpToToday(int id) async {
    try {
      final skipped = await _taskRepo.catchUpToToday(id);
      await loadData();
      return skipped;
    } catch (e) {
      state = state.copyWith(error: e.toString());
      return 0;
    }
  }

  Future<void> rescheduleTask(int id, DateTime newDate) async {
    try {
      await _taskRepo.rescheduleTask(id, newDate);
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

  Future<void> deleteThisOnlyRecurring(int id) async {
    try {
      await _taskRepo.deleteThisOnlyRecurring(id);
      await loadData();
    } catch (e) {
      state = state.copyWith(error: e.toString());
    }
  }

  Future<void> deleteThisAndFuture(int id) async {
    try {
      await _taskRepo.deleteThisAndFuture(id);
      await loadData();
    } catch (e) {
      state = state.copyWith(error: e.toString());
    }
  }

  Future<void> deleteEntireSeries(String seriesId) async {
    try {
      await _taskRepo.deleteEntireSeries(seriesId);
      await loadData();
    } catch (e) {
      state = state.copyWith(error: e.toString());
    }
  }

  Future<void> toggleSeriesPaused(String seriesId, bool paused) async {
    try {
      await _taskRepo.toggleSeriesPaused(seriesId, paused);
      await loadData();
    } catch (e) {
      state = state.copyWith(error: e.toString());
    }
  }

  Future<void> updateThisAndFuture(TaskItem task) async {
    try {
      await _taskRepo.updateThisAndFuture(task);
      await loadData();
    } catch (e) {
      state = state.copyWith(error: e.toString());
    }
  }

  void updateFilter(TaskFilterState filter) {
    state = state.copyWith(filter: filter);
  }

  void clearFilter() {
    state = state.copyWith(filter: TaskFilterState.empty);
  }
}

final tasksProvider = StateNotifierProvider<TasksController, TasksState>(
  (ref) => TasksController(),
);
