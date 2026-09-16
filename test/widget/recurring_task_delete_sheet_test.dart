import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lifeflow/features/tasks/recurring_task_delete_sheet.dart';
import 'package:lifeflow/features/tasks/tasks_controller.dart';
import 'package:lifeflow/features/dashboard/dashboard_conroller.dart';
import 'package:lifeflow/data/models/task_item.dart';
import 'helpers/test_helpers.dart';

/// A FakeTasksController that records which delete-family method was called,
/// instead of a mocktail Mock — StateNotifierProvider.overrideWith requires a
/// real (or fake) instance, and mocktail `Mock<TasksController>` would not
/// satisfy the `StateNotifier<TasksState>` supertype cleanly here, so we track
/// calls the same way the other Fake*Controllers in test_helpers.dart do.
class _RecordingTasksController extends TasksController {
  _RecordingTasksController() : super();

  int? deleteTaskCalledWith;
  int? deleteThisOnlyRecurringCalledWith;
  int? deleteThisAndFutureCalledWith;
  String? deleteEntireSeriesCalledWith;

  @override
  Future<void> loadData() async {}
  @override
  Future<void> deleteTask(int id) async {
    deleteTaskCalledWith = id;
  }

  @override
  Future<void> deleteThisOnlyRecurring(int id) async {
    deleteThisOnlyRecurringCalledWith = id;
  }

  @override
  Future<void> deleteThisAndFuture(int id) async {
    deleteThisAndFutureCalledWith = id;
  }

  @override
  Future<void> deleteEntireSeries(String seriesId) async {
    deleteEntireSeriesCalledWith = seriesId;
  }
}

Widget _harness(TaskItem task, _RecordingTasksController fakeController) {
  return ProviderScope(
    overrides: [
      tasksProvider.overrideWith((_) => fakeController),
      dashboardProvider.overrideWith((_) => FakeDashboardController(DashboardState())),
    ],
    child: MaterialApp(
      home: Builder(
        builder: (context) {
          return Scaffold(
            body: Consumer(
              builder: (context, ref, _) {
                return ElevatedButton(
                  onPressed: () => showTaskDeleteOptions(context, ref, task),
                  child: const Text('Delete'),
                );
              },
            ),
          );
        },
      ),
    ),
  );
}

/// The bottom sheet has three ListTiles with subtitles and needs more height
/// than the default 800x600 test surface; enlarge it so nothing overflows.
Future<void> _pumpWithRoom(WidgetTester tester, Widget widget) async {
  tester.view.physicalSize = const Size(1080, 2400);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(widget);
}

void main() {
  group('showTaskDeleteOptions', () {
    testWidgets('non-recurring task shows a simple confirm dialog', (tester) async {
      final task = makeTask(title: 'Buy milk', isRecurring: false);
      task.id = 42;
      final fake = _RecordingTasksController();

      await _pumpWithRoom(tester, _harness(task, fake));
      await tester.tap(find.text('Delete'));
      await tester.pumpAndSettle();

      expect(find.text('Delete Task'), findsOneWidget);
      expect(find.text('Delete "Buy milk"?'), findsOneWidget);
      expect(find.text('This occurrence only'), findsNothing);

      await tester.tap(find.text('Delete').last);
      await tester.pumpAndSettle();

      expect(fake.deleteTaskCalledWith, 42);
      expect(fake.deleteThisOnlyRecurringCalledWith, isNull);
    });

    testWidgets('completed recurring task shows a simple confirm dialog (not the sheet)',
        (tester) async {
      final task = makeTask(
        title: 'Finished series',
        isRecurring: true,
        seriesId: 'series-1',
        isCompleted: true,
      );
      task.id = 7;
      final fake = _RecordingTasksController();

      await _pumpWithRoom(tester, _harness(task, fake));
      await tester.tap(find.text('Delete'));
      await tester.pumpAndSettle();

      expect(find.text('Delete Task'), findsOneWidget);
      expect(find.text('This occurrence only'), findsNothing);
    });

    testWidgets('active recurring task shows the three-way sheet', (tester) async {
      final task = makeTask(
        title: 'Water plants',
        isRecurring: true,
        seriesId: 'series-1',
        isCompleted: false,
      );
      task.id = 10;
      final fake = _RecordingTasksController();

      await _pumpWithRoom(tester, _harness(task, fake));
      await tester.tap(find.text('Delete'));
      await tester.pumpAndSettle();

      expect(find.text('This occurrence only'), findsOneWidget);
      expect(find.text('This and all future occurrences'), findsOneWidget);
      expect(find.text('Entire series (including history)'), findsOneWidget);
    });

    testWidgets('"Entire series" option is hidden when task.seriesId is null',
        (tester) async {
      final task = makeTask(
        title: 'Legacy recurring task',
        isRecurring: true,
        seriesId: null,
        isCompleted: false,
      );
      task.id = 11;
      final fake = _RecordingTasksController();

      await _pumpWithRoom(tester, _harness(task, fake));
      await tester.tap(find.text('Delete'));
      await tester.pumpAndSettle();

      expect(find.text('This occurrence only'), findsOneWidget);
      expect(find.text('This and all future occurrences'), findsOneWidget);
      expect(find.text('Entire series (including history)'), findsNothing);
    });

    testWidgets('tapping "This occurrence only" calls deleteThisOnlyRecurring',
        (tester) async {
      final task = makeTask(
        title: 'Water plants',
        isRecurring: true,
        seriesId: 'series-1',
        isCompleted: false,
      );
      task.id = 20;
      final fake = _RecordingTasksController();

      await _pumpWithRoom(tester, _harness(task, fake));
      await tester.tap(find.text('Delete'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('This occurrence only'));
      await tester.pumpAndSettle();

      expect(fake.deleteThisOnlyRecurringCalledWith, 20);
      expect(fake.deleteThisAndFutureCalledWith, isNull);
      expect(fake.deleteEntireSeriesCalledWith, isNull);
    });

    testWidgets('tapping "This and all future occurrences" calls deleteThisAndFuture',
        (tester) async {
      final task = makeTask(
        title: 'Water plants',
        isRecurring: true,
        seriesId: 'series-1',
        isCompleted: false,
      );
      task.id = 21;
      final fake = _RecordingTasksController();

      await _pumpWithRoom(tester, _harness(task, fake));
      await tester.tap(find.text('Delete'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('This and all future occurrences'));
      await tester.pumpAndSettle();

      expect(fake.deleteThisAndFutureCalledWith, 21);
      expect(fake.deleteThisOnlyRecurringCalledWith, isNull);
      expect(fake.deleteEntireSeriesCalledWith, isNull);
    });

    testWidgets('tapping "Entire series" calls deleteEntireSeries with the seriesId',
        (tester) async {
      final task = makeTask(
        title: 'Water plants',
        isRecurring: true,
        seriesId: 'series-xyz',
        isCompleted: false,
      );
      task.id = 22;
      final fake = _RecordingTasksController();

      await _pumpWithRoom(tester, _harness(task, fake));
      await tester.tap(find.text('Delete'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Entire series (including history)'));
      await tester.pumpAndSettle();

      expect(fake.deleteEntireSeriesCalledWith, 'series-xyz');
      expect(fake.deleteThisOnlyRecurringCalledWith, isNull);
      expect(fake.deleteThisAndFutureCalledWith, isNull);
    });
  });
}
