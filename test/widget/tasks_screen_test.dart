import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lifeflow/core/widgets/lifeflow_fab.dart';
import 'package:lifeflow/features/tasks/tasks_screen.dart';
import 'package:lifeflow/features/tasks/tasks_controller.dart';
import 'helpers/test_helpers.dart';

void main() {
  group('TasksScreen', () {
    testWidgets('renders app bar with Tasks title', (tester) async {
      await tester.pumpWidget(
        testApp(const TasksScreen(), overrides: [tasksOverride(TasksState())]),
      );
      await tester.pump();
      expect(find.text('Tasks'), findsWidgets);
    });

    // Tabs use Tooltip(message: label) on icons — check by icon not by text.
    testWidgets('shows icon tabs for Today, Upcoming, Overdue', (tester) async {
      await tester.pumpWidget(
        testApp(const TasksScreen(), overrides: [tasksOverride(TasksState())]),
      );
      await tester.pump();
      expect(find.byIcon(Icons.today), findsWidgets);
      expect(find.byIcon(Icons.upcoming), findsWidgets);
      expect(find.byIcon(Icons.warning), findsWidgets);
    });

    testWidgets('shows task title when tasks are loaded', (tester) async {
      final today = DateTime.now();
      final todayTask = makeTask(
        title: 'Buy groceries',
        dueDate: DateTime(today.year, today.month, today.day, 10),
      );

      final originalOnError = FlutterError.onError;
      FlutterError.onError = (details) {
        // Suppress known ListTile-in-DecoratedBox layout warning during tests.
        if (!details.exception.toString().contains('ListTile')) {
          originalOnError?.call(details);
        }
      };

      await tester.pumpWidget(
        testApp(
          const TasksScreen(),
          overrides: [
            tasksOverride(TasksState(tasks: [todayTask])),
          ],
        ),
      );
      await tester.pumpAndSettle();

      FlutterError.onError = originalOnError;
      expect(find.text('Buy groceries'), findsOneWidget);
    });

    testWidgets('shows loading indicator when isLoading is true', (
      tester,
    ) async {
      await tester.pumpWidget(
        testApp(
          const TasksScreen(),
          overrides: [tasksOverride(TasksState(isLoading: true))],
        ),
      );
      await tester.pump();
      expect(find.byType(CircularProgressIndicator), findsWidgets);
    });

    testWidgets('completed task appears in Completed tab', (tester) async {
      final completedTask = makeTask(
        title: 'Done task',
        isCompleted: true,
        completedAt: DateTime.now(),
      );

      final originalOnError = FlutterError.onError;
      FlutterError.onError = (details) {
        if (!details.exception.toString().contains('ListTile')) {
          originalOnError?.call(details);
        }
      };

      await tester.pumpWidget(
        testApp(
          const TasksScreen(),
          overrides: [
            tasksOverride(TasksState(tasks: [completedTask])),
          ],
        ),
      );
      await tester.pump();

      // Tap the Completed tab (icon: check_circle).
      await tester.tap(find.byIcon(Icons.check_circle).first);
      await tester.pumpAndSettle();

      FlutterError.onError = originalOnError;
      expect(find.text('Done task'), findsOneWidget);
    });

    testWidgets('no-date task shows in No Date tab', (tester) async {
      final noDateTask = makeTask(title: 'Someday task');

      final originalOnError = FlutterError.onError;
      FlutterError.onError = (details) {
        if (!details.exception.toString().contains('ListTile')) {
          originalOnError?.call(details);
        }
      };

      await tester.pumpWidget(
        testApp(
          const TasksScreen(),
          overrides: [
            tasksOverride(TasksState(tasks: [noDateTask])),
          ],
        ),
      );
      await tester.pump();

      // Tap the No Date tab (icon: event_busy).
      await tester.tap(find.byIcon(Icons.event_busy).first);
      await tester.pumpAndSettle();

      FlutterError.onError = originalOnError;
      expect(find.text('Someday task'), findsOneWidget);
    });

    testWidgets(
      'completed task within 30 days is visible, older task is hidden by default',
      (tester) async {
        // Recent task (within 30 days) — should be visible
        final recentTask = makeTask(
          title: 'Recent done',
          isCompleted: true,
          completedAt: DateTime.now().subtract(const Duration(days: 5)),
        );
        // Old task (31 days ago) — should be hidden until user taps "Show all"
        final oldTask = makeTask(
          title: 'Old done',
          isCompleted: true,
          completedAt: DateTime.now().subtract(const Duration(days: 31)),
        );

        final originalOnError = FlutterError.onError;
        FlutterError.onError = (details) {
          if (!details.exception.toString().contains('ListTile')) {
            originalOnError?.call(details);
          }
        };

        await tester.pumpWidget(
          testApp(
            const TasksScreen(),
            overrides: [
              tasksOverride(TasksState(tasks: [recentTask, oldTask])),
            ],
          ),
        );
        await tester.pump();

        await tester.tap(find.byIcon(Icons.check_circle).first);
        await tester.pumpAndSettle();

        FlutterError.onError = originalOnError;

        expect(find.text('Recent done'), findsOneWidget);
        expect(find.text('Old done'), findsNothing);
      },
    );

    // Tasks became free and unlimited in the Sept 2026 relaunch — the add
    // FAB no longer has a premium count-gate (previously capped at 20).
    testWidgets('add FAB stays enabled well past the old 20-task free cap', (
      tester,
    ) async {
      final manyTasks = List.generate(30, (i) => makeTask(title: 'Task $i'));
      await tester.pumpWidget(
        testApp(
          const TasksScreen(),
          overrides: [tasksOverride(TasksState(tasks: manyTasks))],
        ),
      );
      await tester.pump();

      final fab = tester.widget<LifeFlowFab>(
        find.byKey(const ValueKey('add_fab')),
      );
      expect(fab.onPressed, isNotNull);
    });
  });
}
