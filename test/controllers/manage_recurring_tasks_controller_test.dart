import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:lifeflow/features/tasks/manage_recurring_tasks_controller.dart';
import 'package:lifeflow/data/repositories/task_repository.dart';
import 'package:lifeflow/data/models/task_item.dart';

class MockTaskRepository extends Mock implements TaskRepository {}

TaskItem _makeTask({
  int id = 1,
  String title = 'Task',
  bool isCompleted = false,
  bool isRecurring = true,
  bool isSeriesPaused = false,
  String? seriesId = 'series-1',
  RecurrenceType recurrenceType = RecurrenceType.weekly,
  int recurrenceInterval = 1,
  DateTime? dueDate,
}) {
  final task = TaskItem()
    ..id = id
    ..uid = 'uid-$id'
    ..title = title
    ..isCompleted = isCompleted
    ..isRecurring = isRecurring
    ..isSeriesPaused = isSeriesPaused
    ..seriesId = seriesId
    ..recurrenceType = recurrenceType
    ..recurrenceInterval = recurrenceInterval
    ..priority = TaskPriority.medium
    ..dueDate = dueDate
    ..createdAt = DateTime.now()
    ..updatedAt = DateTime.now();
  return task;
}

void main() {
  late MockTaskRepository mockRepo;
  late ManageRecurringTasksController controller;

  setUp(() {
    mockRepo = MockTaskRepository();
    controller = ManageRecurringTasksController(taskRepo: mockRepo);
  });

  // ── initial state ────────────────────────────────────────────────────────────
  group('ManageRecurringTasksController initial state', () {
    test('starts with empty series, no loading, no error', () {
      expect(controller.state.series, isEmpty);
      expect(controller.state.isLoading, isFalse);
      expect(controller.state.error, isNull);
      expect(controller.state.active, isEmpty);
      expect(controller.state.paused, isEmpty);
    });
  });

  // ── loadData ─────────────────────────────────────────────────────────────────
  group('ManageRecurringTasksController.loadData', () {
    test('splits series into active vs paused', () async {
      final activeTask = _makeTask(id: 1, seriesId: 'series-active', isSeriesPaused: false);
      final pausedTask = _makeTask(id: 2, seriesId: 'series-paused', isSeriesPaused: true);
      when(() => mockRepo.getSeriesRepresentatives())
          .thenAnswer((_) async => [activeTask, pausedTask]);

      await controller.loadData();

      expect(controller.state.isLoading, isFalse);
      expect(controller.state.error, isNull);
      expect(controller.state.series.length, 2);
      expect(controller.state.active.map((t) => t.seriesId), ['series-active']);
      expect(controller.state.paused.map((t) => t.seriesId), ['series-paused']);
    });

    test('active and paused lists are sorted by due date ascending', () async {
      final later = _makeTask(
        id: 1,
        seriesId: 'series-later',
        dueDate: DateTime(2026, 5, 1),
      );
      final sooner = _makeTask(
        id: 2,
        seriesId: 'series-sooner',
        dueDate: DateTime(2026, 1, 1),
      );
      when(() => mockRepo.getSeriesRepresentatives())
          .thenAnswer((_) async => [later, sooner]);

      await controller.loadData();

      expect(controller.state.active.map((t) => t.seriesId), [
        'series-sooner',
        'series-later',
      ]);
    });

    test('sets error state when repository throws', () async {
      when(() => mockRepo.getSeriesRepresentatives())
          .thenThrow(Exception('DB error'));

      await controller.loadData();

      expect(controller.state.isLoading, isFalse);
      expect(controller.state.error, isNotNull);
      expect(controller.state.error, contains('DB error'));
    });
  });

  // ── togglePaused ─────────────────────────────────────────────────────────────
  group('ManageRecurringTasksController.togglePaused', () {
    test('pauses an active series and reloads', () async {
      final active = _makeTask(id: 1, seriesId: 'series-1', isSeriesPaused: false);
      when(() => mockRepo.toggleSeriesPaused('series-1', true)).thenAnswer((_) async {});
      when(() => mockRepo.getSeriesRepresentatives()).thenAnswer((_) async => []);

      await controller.togglePaused(active);

      verify(() => mockRepo.toggleSeriesPaused('series-1', true)).called(1);
      verify(() => mockRepo.getSeriesRepresentatives()).called(1);
    });

    test('resumes a paused series and reloads', () async {
      final paused = _makeTask(id: 1, seriesId: 'series-1', isSeriesPaused: true);
      when(() => mockRepo.toggleSeriesPaused('series-1', false)).thenAnswer((_) async {});
      when(() => mockRepo.getSeriesRepresentatives()).thenAnswer((_) async => []);

      await controller.togglePaused(paused);

      verify(() => mockRepo.toggleSeriesPaused('series-1', false)).called(1);
    });

    test('does nothing when representative has no seriesId', () async {
      final noSeries = _makeTask(id: 1, seriesId: null);

      await controller.togglePaused(noSeries);

      verifyNever(() => mockRepo.toggleSeriesPaused(any(), any()));
    });

    test('sets error when repository throws', () async {
      final active = _makeTask(id: 1, seriesId: 'series-1', isSeriesPaused: false);
      when(() => mockRepo.toggleSeriesPaused('series-1', true))
          .thenThrow(Exception('Toggle failed'));

      await controller.togglePaused(active);

      expect(controller.state.error, isNotNull);
      expect(controller.state.error, contains('Toggle failed'));
    });
  });

  // ── deleteSeries ─────────────────────────────────────────────────────────────
  group('ManageRecurringTasksController.deleteSeries', () {
    test('calls repository then reloads', () async {
      when(() => mockRepo.deleteEntireSeries('series-1')).thenAnswer((_) async {});
      when(() => mockRepo.getSeriesRepresentatives()).thenAnswer((_) async => []);

      await controller.deleteSeries('series-1');

      verify(() => mockRepo.deleteEntireSeries('series-1')).called(1);
      verify(() => mockRepo.getSeriesRepresentatives()).called(1);
    });

    test('sets error when repository throws', () async {
      when(() => mockRepo.deleteEntireSeries('series-1'))
          .thenThrow(Exception('Delete failed'));

      await controller.deleteSeries('series-1');

      expect(controller.state.error, isNotNull);
      expect(controller.state.error, contains('Delete failed'));
    });
  });

  // ── findCleanupCandidates ────────────────────────────────────────────────────
  group('ManageRecurringTasksController.findCleanupCandidates', () {
    test('finds dead series sharing a title+schedule signature', () async {
      final dead1 = _makeTask(
        id: 1,
        title: 'Water plants',
        seriesId: 'series-dead-1',
        isCompleted: true,
        recurrenceType: RecurrenceType.weekly,
        recurrenceInterval: 1,
      );
      final dead2 = _makeTask(
        id: 2,
        title: 'Water plants',
        seriesId: 'series-dead-2',
        isCompleted: true,
        recurrenceType: RecurrenceType.weekly,
        recurrenceInterval: 1,
      );
      when(() => mockRepo.getAll()).thenAnswer((_) async => [dead1, dead2]);

      final candidates = await controller.findCleanupCandidates();

      expect(candidates.length, 2);
      expect(
        candidates.map((t) => t.seriesId),
        containsAll(['series-dead-1', 'series-dead-2']),
      );
    });

    test('excludes a series that still has a live (non-completed) occurrence', () async {
      final live = _makeTask(
        id: 1,
        title: 'Water plants',
        seriesId: 'series-live',
        isCompleted: false,
      );
      final dead = _makeTask(
        id: 2,
        title: 'Water plants',
        seriesId: 'series-dead',
        isCompleted: true,
      );
      when(() => mockRepo.getAll()).thenAnswer((_) async => [live, dead]);

      final candidates = await controller.findCleanupCandidates();

      expect(candidates, isEmpty);
    });

    test('excludes a single dead series with no matching duplicate', () async {
      final dead = _makeTask(
        id: 1,
        title: 'Unique task',
        seriesId: 'series-only',
        isCompleted: true,
      );
      when(() => mockRepo.getAll()).thenAnswer((_) async => [dead]);

      final candidates = await controller.findCleanupCandidates();

      expect(candidates, isEmpty);
    });

    test('excludes non-recurring tasks entirely', () async {
      final nonRecurring = _makeTask(
        id: 1,
        title: 'One-off',
        isRecurring: false,
        isCompleted: true,
        seriesId: null,
      );
      when(() => mockRepo.getAll()).thenAnswer((_) async => [nonRecurring]);

      final candidates = await controller.findCleanupCandidates();

      expect(candidates, isEmpty);
    });

    test('different recurrence schedules are not treated as duplicates', () async {
      final weekly = _makeTask(
        id: 1,
        title: 'Water plants',
        seriesId: 'series-weekly',
        isCompleted: true,
        recurrenceType: RecurrenceType.weekly,
      );
      final monthly = _makeTask(
        id: 2,
        title: 'Water plants',
        seriesId: 'series-monthly',
        isCompleted: true,
        recurrenceType: RecurrenceType.monthly,
      );
      when(() => mockRepo.getAll()).thenAnswer((_) async => [weekly, monthly]);

      final candidates = await controller.findCleanupCandidates();

      expect(candidates, isEmpty);
    });
  });

  // ── cleanupDuplicates ────────────────────────────────────────────────────────
  group('ManageRecurringTasksController.cleanupDuplicates', () {
    test('deletes every candidate series and reloads', () async {
      final dead1 = _makeTask(
        id: 1,
        title: 'Water plants',
        seriesId: 'series-dead-1',
        isCompleted: true,
      );
      final dead2 = _makeTask(
        id: 2,
        title: 'Water plants',
        seriesId: 'series-dead-2',
        isCompleted: true,
      );
      when(() => mockRepo.getAll()).thenAnswer((_) async => [dead1, dead2]);
      when(() => mockRepo.deleteEntireSeries(any())).thenAnswer((_) async {});
      when(() => mockRepo.getSeriesRepresentatives()).thenAnswer((_) async => []);

      final deleted = await controller.cleanupDuplicates();

      expect(deleted, 2);
      verify(() => mockRepo.deleteEntireSeries('series-dead-1')).called(1);
      verify(() => mockRepo.deleteEntireSeries('series-dead-2')).called(1);
      verify(() => mockRepo.getSeriesRepresentatives()).called(1);
    });

    test('returns 0 and never calls delete when there are no candidates', () async {
      when(() => mockRepo.getAll()).thenAnswer((_) async => []);
      when(() => mockRepo.getSeriesRepresentatives()).thenAnswer((_) async => []);

      final deleted = await controller.cleanupDuplicates();

      expect(deleted, 0);
      verifyNever(() => mockRepo.deleteEntireSeries(any()));
    });

    // NOTE: candidates carry a null seriesId for legacy recurring tasks created
    // before the seriesId field existed (see the seriesId doc comment in
    // task_item.dart). findCleanupCandidates still surfaces them (it keys by
    // 'row_$id' internally). cleanupDuplicates deletes these by individual row
    // id (TaskRepository.delete) since it can't call deleteEntireSeries(null)
    // — this keeps the "Found N" / "Removed N" counts shown to the user
    // consistent instead of silently under-deleting.
    test('deletes candidates with a null seriesId (legacy rows) individually', () async {
      final legacy1 = _makeTask(
        id: 1,
        title: 'Legacy task',
        seriesId: null,
        isCompleted: true,
      );
      final legacy2 = _makeTask(
        id: 2,
        title: 'Legacy task',
        seriesId: null,
        isCompleted: true,
      );
      when(() => mockRepo.getAll()).thenAnswer((_) async => [legacy1, legacy2]);
      when(() => mockRepo.getSeriesRepresentatives()).thenAnswer((_) async => []);
      when(() => mockRepo.delete(any())).thenAnswer((_) async {});

      final candidates = await controller.findCleanupCandidates();
      expect(candidates.length, 2, reason: 'both legacy rows are surfaced as candidates');

      final deleted = await controller.cleanupDuplicates();

      expect(deleted, 2);
      verify(() => mockRepo.delete(1)).called(1);
      verify(() => mockRepo.delete(2)).called(1);
      verifyNever(() => mockRepo.deleteEntireSeries(any()));
    });
  });

  // ── error handling ───────────────────────────────────────────────────────────
  // Previously these propagated uncaught (no try/catch around the repository
  // call); now both are wrapped like every other controller method, catching
  // the error into state.error instead of throwing out of the widget layer.
  group('ManageRecurringTasksController error handling', () {
    test('findCleanupCandidates catches repository errors into state.error', () async {
      when(() => mockRepo.getAll()).thenThrow(Exception('getAll failed'));

      final candidates = await controller.findCleanupCandidates();

      expect(candidates, isEmpty);
      expect(controller.state.error, contains('getAll failed'));
    });

    test('cleanupDuplicates catches repository errors into state.error', () async {
      when(() => mockRepo.getAll()).thenThrow(Exception('getAll failed'));

      final deleted = await controller.cleanupDuplicates();

      expect(deleted, 0);
      expect(controller.state.error, contains('getAll failed'));
    });
  });
}
