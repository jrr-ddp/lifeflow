import 'package:flutter_test/flutter_test.dart';
import 'package:lifeflow/features/tasks/tasks_controller.dart';
import 'package:lifeflow/data/models/task_item.dart';

TaskItem _makeTask({
  bool isCompleted = false,
  bool isReminderOnly = false,
  TaskType taskType = TaskType.personal,
  TaskPriority priority = TaskPriority.medium,
  DateTime? dueDate,
}) {
  final task = TaskItem()
    ..uid = 'uid-${DateTime.now().microsecondsSinceEpoch}'
    ..title = 'Test Task'
    ..isCompleted = isCompleted
    ..isReminderOnly = isReminderOnly
    ..taskType = taskType
    ..priority = priority
    ..dueDate = dueDate
    ..createdAt = DateTime.now()
    ..updatedAt = DateTime.now();
  return task;
}

void main() {
  // ── TaskFilterState ───────────────────────────────────────────────────────────
  group('TaskFilterState.isActive', () {
    test('empty filter is not active', () {
      expect(TaskFilterState.empty.isActive, isFalse);
    });

    test('filter with selectedTypes is active', () {
      const filter = TaskFilterState(selectedTypes: {TaskType.work});
      expect(filter.isActive, isTrue);
    });

    test('filter with selectedPriorities is active', () {
      const filter = TaskFilterState(selectedPriorities: {TaskPriority.urgent});
      expect(filter.isActive, isTrue);
    });

    test('remindersOnly filter is active', () {
      const filter = TaskFilterState(remindersOnly: true);
      expect(filter.isActive, isTrue);
    });
  });

  group('TaskFilterState.activeCount', () {
    test('empty filter has activeCount 0', () {
      expect(TaskFilterState.empty.activeCount, 0);
    });

    test('all three active = count 3', () {
      const filter = TaskFilterState(
        selectedTypes: {TaskType.work},
        selectedPriorities: {TaskPriority.high},
        remindersOnly: true,
      );
      expect(filter.activeCount, 3);
    });

    test('types + priorities = count 2', () {
      const filter = TaskFilterState(
        selectedTypes: {TaskType.shopping},
        selectedPriorities: {TaskPriority.low},
      );
      expect(filter.activeCount, 2);
    });
  });

  group('TaskFilterState.matches', () {
    test('empty filter matches everything', () {
      final task = _makeTask(taskType: TaskType.work, priority: TaskPriority.urgent);
      expect(TaskFilterState.empty.matches(task), isTrue);
    });

    test('type filter matches correct type', () {
      const filter = TaskFilterState(selectedTypes: {TaskType.shopping});
      final shoppingTask = _makeTask(taskType: TaskType.shopping);
      final workTask = _makeTask(taskType: TaskType.work);
      expect(filter.matches(shoppingTask), isTrue);
      expect(filter.matches(workTask), isFalse);
    });

    test('priority filter matches correct priority', () {
      const filter = TaskFilterState(selectedPriorities: {TaskPriority.high});
      final highTask = _makeTask(priority: TaskPriority.high);
      final lowTask = _makeTask(priority: TaskPriority.low);
      expect(filter.matches(highTask), isTrue);
      expect(filter.matches(lowTask), isFalse);
    });

    test('remindersOnly filters out non-reminder tasks', () {
      const filter = TaskFilterState(remindersOnly: true);
      final reminderTask = _makeTask(isReminderOnly: true);
      final normalTask = _makeTask(isReminderOnly: false);
      expect(filter.matches(reminderTask), isTrue);
      expect(filter.matches(normalTask), isFalse);
    });

    test('combined filters use AND logic', () {
      const filter = TaskFilterState(
        selectedTypes: {TaskType.work},
        selectedPriorities: {TaskPriority.urgent},
      );
      final match = _makeTask(taskType: TaskType.work, priority: TaskPriority.urgent);
      final wrongType = _makeTask(taskType: TaskType.shopping, priority: TaskPriority.urgent);
      final wrongPriority = _makeTask(taskType: TaskType.work, priority: TaskPriority.low);
      expect(filter.matches(match), isTrue);
      expect(filter.matches(wrongType), isFalse);
      expect(filter.matches(wrongPriority), isFalse);
    });
  });

  group('TaskFilterState.copyWith', () {
    test('preserves unchanged fields', () {
      const original = TaskFilterState(
        selectedTypes: {TaskType.work},
        remindersOnly: true,
      );
      final updated = original.copyWith(remindersOnly: false);
      expect(updated.selectedTypes, {TaskType.work});
      expect(updated.remindersOnly, isFalse);
    });
  });

  // ── TasksState computed properties ────────────────────────────────────────────
  group('TasksState.todayTasks', () {
    test('includes task due today', () {
      final today = DateTime.now();
      final todayTask = _makeTask(
        dueDate: DateTime(today.year, today.month, today.day, 10, 0),
      );
      final state = TasksState(tasks: [todayTask]);
      expect(state.todayTasks, contains(todayTask));
    });

    test('excludes completed tasks', () {
      final today = DateTime.now();
      final completedTask = _makeTask(
        isCompleted: true,
        dueDate: DateTime(today.year, today.month, today.day),
      );
      final state = TasksState(tasks: [completedTask]);
      expect(state.todayTasks, isEmpty);
    });

    test('excludes tasks due tomorrow', () {
      final tomorrow = DateTime.now().add(const Duration(days: 1));
      final tomorrowTask = _makeTask(
        dueDate: DateTime(tomorrow.year, tomorrow.month, tomorrow.day, 9, 0),
      );
      final state = TasksState(tasks: [tomorrowTask]);
      expect(state.todayTasks, isEmpty);
    });

    test('excludes overdue tasks (yesterday)', () {
      final yesterday = DateTime.now().subtract(const Duration(days: 1));
      final overdueTask = _makeTask(
        dueDate: DateTime(yesterday.year, yesterday.month, yesterday.day),
      );
      final state = TasksState(tasks: [overdueTask]);
      expect(state.todayTasks, isEmpty);
    });
  });

  group('TasksState.overdueTasks', () {
    test('includes overdue task', () {
      final yesterday = DateTime.now().subtract(const Duration(days: 1));
      final task = _makeTask(
        dueDate: DateTime(yesterday.year, yesterday.month, yesterday.day),
      );
      final state = TasksState(tasks: [task]);
      expect(state.overdueTasks, contains(task));
    });

    test('excludes reminder-only tasks from overdue', () {
      final yesterday = DateTime.now().subtract(const Duration(days: 1));
      final reminderTask = _makeTask(
        isReminderOnly: true,
        dueDate: DateTime(yesterday.year, yesterday.month, yesterday.day),
      );
      final state = TasksState(tasks: [reminderTask]);
      expect(state.overdueTasks, isEmpty);
    });

    test('excludes completed tasks', () {
      final yesterday = DateTime.now().subtract(const Duration(days: 1));
      final completed = _makeTask(
        isCompleted: true,
        dueDate: DateTime(yesterday.year, yesterday.month, yesterday.day),
      );
      final state = TasksState(tasks: [completed]);
      expect(state.overdueTasks, isEmpty);
    });
  });

  group('TasksState.completedTasks', () {
    test('includes completed tasks', () {
      final task = _makeTask(isCompleted: true);
      final state = TasksState(tasks: [task]);
      expect(state.completedTasks, contains(task));
    });

    test('excludes pending tasks', () {
      final task = _makeTask(isCompleted: false);
      final state = TasksState(tasks: [task]);
      expect(state.completedTasks, isEmpty);
    });
  });

  group('TasksState.noDateTasks', () {
    test('includes tasks without due date', () {
      final task = _makeTask();
      final state = TasksState(tasks: [task]);
      expect(state.noDateTasks, contains(task));
    });

    test('excludes tasks with due date', () {
      final task = _makeTask(dueDate: DateTime.now());
      final state = TasksState(tasks: [task]);
      expect(state.noDateTasks, isEmpty);
    });

    test('excludes completed tasks', () {
      final task = _makeTask(isCompleted: true);
      final state = TasksState(tasks: [task]);
      expect(state.noDateTasks, isEmpty);
    });
  });

  group('TasksState.rawTodayCount / rawOverdueCount', () {
    test('rawTodayCount counts today tasks accurately', () {
      final today = DateTime.now();
      final todayTask = _makeTask(
        dueDate: DateTime(today.year, today.month, today.day, 10),
      );
      final state = TasksState(tasks: [todayTask, _makeTask()]);
      expect(state.rawTodayCount, 1);
    });

    test('rawOverdueCount counts overdue non-reminder tasks', () {
      final yesterday = DateTime.now().subtract(const Duration(days: 1));
      final overdue = _makeTask(
        dueDate: DateTime(yesterday.year, yesterday.month, yesterday.day),
      );
      final reminderOverdue = _makeTask(
        isReminderOnly: true,
        dueDate: DateTime(yesterday.year, yesterday.month, yesterday.day),
      );
      final state = TasksState(tasks: [overdue, reminderOverdue]);
      expect(state.rawOverdueCount, 1);
    });
  });
}
