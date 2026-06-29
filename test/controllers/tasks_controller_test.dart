import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:lifeflow/features/tasks/tasks_controller.dart';
import 'package:lifeflow/data/repositories/task_repository.dart';
import 'package:lifeflow/data/models/task_item.dart';

class MockTaskRepository extends Mock implements TaskRepository {}

TaskItem _makeTask({
  int id = 1,
  bool isCompleted = false,
  TaskPriority priority = TaskPriority.medium,
  DateTime? dueDate,
}) {
  final task = TaskItem()
    ..uid = 'uid-$id'
    ..title = 'Task $id'
    ..isCompleted = isCompleted
    ..priority = priority
    ..dueDate = dueDate
    ..createdAt = DateTime.now()
    ..updatedAt = DateTime.now();
  return task;
}

void main() {
  late MockTaskRepository mockRepo;
  late TasksController controller;

  setUp(() {
    mockRepo = MockTaskRepository();
    controller = TasksController(taskRepo: mockRepo);
    // cleanupDuplicateTasks is called at the start of every loadData(); stub it
    // as a no-op so all tests that trigger loadData don't need individual stubs.
    when(() => mockRepo.cleanupDuplicateTasks()).thenAnswer((_) async {});
  });

  // ── loadData ─────────────────────────────────────────────────────────────────
  group('TasksController.loadData', () {
    test('sets isLoading true then false on success', () async {
      final tasks = [_makeTask(id: 1), _makeTask(id: 2)];
      when(() => mockRepo.getAll()).thenAnswer((_) async => tasks);

      await controller.loadData();

      expect(controller.state.isLoading, isFalse);
      expect(controller.state.tasks.length, 2);
      expect(controller.state.error, isNull);
    });

    test('sets error state when repository throws', () async {
      when(() => mockRepo.getAll()).thenThrow(Exception('DB error'));

      await controller.loadData();

      expect(controller.state.isLoading, isFalse);
      expect(controller.state.error, isNotNull);
      expect(controller.state.error, contains('DB error'));
    });

    test('replaces previous tasks on reload', () async {
      final firstBatch = [_makeTask(id: 1)];
      final secondBatch = [_makeTask(id: 1), _makeTask(id: 2)];
      var callCount = 0;
      when(() => mockRepo.getAll()).thenAnswer((_) async {
        callCount++;
        return callCount == 1 ? firstBatch : secondBatch;
      });

      await controller.loadData();
      expect(controller.state.tasks.length, 1);

      await controller.loadData();
      expect(controller.state.tasks.length, 2);
    });
  });

  // ── toggleComplete ───────────────────────────────────────────────────────────
  group('TasksController.toggleComplete', () {
    test('calls repository then reloads', () async {
      when(() => mockRepo.toggleComplete(1)).thenAnswer((_) async {});
      when(() => mockRepo.getAll()).thenAnswer((_) async => []);

      await controller.toggleComplete(1);

      verify(() => mockRepo.toggleComplete(1)).called(1);
      verify(() => mockRepo.getAll()).called(1);
    });

    test('sets error when toggleComplete throws', () async {
      when(() => mockRepo.toggleComplete(1)).thenThrow(Exception('Toggle failed'));

      await controller.toggleComplete(1);

      expect(controller.state.error, isNotNull);
    });
  });

  // ── deleteTask ───────────────────────────────────────────────────────────────
  group('TasksController.deleteTask', () {
    test('calls delete then reloads', () async {
      when(() => mockRepo.delete(1)).thenAnswer((_) async {});
      when(() => mockRepo.getAll()).thenAnswer((_) async => []);

      await controller.deleteTask(1);

      verify(() => mockRepo.delete(1)).called(1);
      verify(() => mockRepo.getAll()).called(1);
    });

    test('sets error when delete throws', () async {
      when(() => mockRepo.delete(1)).thenThrow(Exception('Delete failed'));

      await controller.deleteTask(1);

      expect(controller.state.error, isNotNull);
    });
  });

  // ── updateFilter / clearFilter ────────────────────────────────────────────────
  group('TasksController filter management', () {
    test('updateFilter applies filter to state', () {
      const filter = TaskFilterState(selectedTypes: {TaskType.work});
      controller.updateFilter(filter);
      expect(controller.state.filter, filter);
    });

    test('clearFilter resets to empty filter', () {
      controller.updateFilter(const TaskFilterState(selectedTypes: {TaskType.work}));
      controller.clearFilter();
      expect(controller.state.filter, TaskFilterState.empty);
    });
  });

  // ── rescheduleTask ────────────────────────────────────────────────────────────
  group('TasksController.rescheduleTask', () {
    test('calls reschedule then reloads', () async {
      final newDate = DateTime.now().add(const Duration(days: 3));
      when(() => mockRepo.rescheduleTask(1, newDate)).thenAnswer((_) async {});
      when(() => mockRepo.getAll()).thenAnswer((_) async => []);

      await controller.rescheduleTask(1, newDate);

      verify(() => mockRepo.rescheduleTask(1, newDate)).called(1);
    });
  });

  // ── skipTask ──────────────────────────────────────────────────────────────────
  group('TasksController.skipTask', () {
    test('calls skipTask then reloads', () async {
      when(() => mockRepo.skipTask(1)).thenAnswer((_) async {});
      when(() => mockRepo.getAll()).thenAnswer((_) async => []);

      await controller.skipTask(1);

      verify(() => mockRepo.skipTask(1)).called(1);
    });
  });

  // ── deleteThisOnlyRecurring ───────────────────────────────────────────────────
  group('TasksController.deleteThisOnlyRecurring', () {
    test('calls repository then reloads', () async {
      when(() => mockRepo.deleteThisOnlyRecurring(5)).thenAnswer((_) async {});
      when(() => mockRepo.getAll()).thenAnswer((_) async => []);

      await controller.deleteThisOnlyRecurring(5);

      verify(() => mockRepo.deleteThisOnlyRecurring(5)).called(1);
      verify(() => mockRepo.getAll()).called(1);
    });

    test('sets error when repository throws', () async {
      when(() => mockRepo.deleteThisOnlyRecurring(5))
          .thenThrow(Exception('Delete only failed'));

      await controller.deleteThisOnlyRecurring(5);

      expect(controller.state.error, isNotNull);
      expect(controller.state.error, contains('Delete only failed'));
    });
  });

  // ── deleteThisAndFuture ───────────────────────────────────────────────────────
  group('TasksController.deleteThisAndFuture', () {
    test('calls repository then reloads', () async {
      when(() => mockRepo.deleteThisAndFuture(7)).thenAnswer((_) async {});
      when(() => mockRepo.getAll()).thenAnswer((_) async => []);

      await controller.deleteThisAndFuture(7);

      verify(() => mockRepo.deleteThisAndFuture(7)).called(1);
      verify(() => mockRepo.getAll()).called(1);
    });

    test('sets error when repository throws', () async {
      when(() => mockRepo.deleteThisAndFuture(7))
          .thenThrow(Exception('Delete future failed'));

      await controller.deleteThisAndFuture(7);

      expect(controller.state.error, isNotNull);
      expect(controller.state.error, contains('Delete future failed'));
    });
  });

  // ── updateThisAndFuture ───────────────────────────────────────────────────────
  group('TasksController.updateThisAndFuture', () {
    test('calls repository then reloads', () async {
      final task = _makeTask(id: 3);
      when(() => mockRepo.updateThisAndFuture(task)).thenAnswer((_) async {});
      when(() => mockRepo.getAll()).thenAnswer((_) async => [task]);

      await controller.updateThisAndFuture(task);

      verify(() => mockRepo.updateThisAndFuture(task)).called(1);
      verify(() => mockRepo.getAll()).called(1);
    });

    test('sets error when repository throws', () async {
      final task = _makeTask(id: 3);
      when(() => mockRepo.updateThisAndFuture(task))
          .thenThrow(Exception('Update future failed'));

      await controller.updateThisAndFuture(task);

      expect(controller.state.error, isNotNull);
      expect(controller.state.error, contains('Update future failed'));
    });
  });

  // ── initial state ─────────────────────────────────────────────────────────────
  group('TasksController initial state', () {
    test('starts with empty tasks, no loading, no error', () {
      expect(controller.state.tasks, isEmpty);
      expect(controller.state.isLoading, isFalse);
      expect(controller.state.error, isNull);
    });
  });
}
