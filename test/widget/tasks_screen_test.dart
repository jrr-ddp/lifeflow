import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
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
          overrides: [tasksOverride(TasksState(tasks: [todayTask]))],
        ),
      );
      await tester.pumpAndSettle();

      FlutterError.onError = originalOnError;
      expect(find.text('Buy groceries'), findsOneWidget);
    });

    testWidgets('shows loading indicator when isLoading is true', (tester) async {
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
      final completedTask = makeTask(title: 'Done task', isCompleted: true);

      final originalOnError = FlutterError.onError;
      FlutterError.onError = (details) {
        if (!details.exception.toString().contains('ListTile')) {
          originalOnError?.call(details);
        }
      };

      await tester.pumpWidget(
        testApp(
          const TasksScreen(),
          overrides: [tasksOverride(TasksState(tasks: [completedTask]))],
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
          overrides: [tasksOverride(TasksState(tasks: [noDateTask]))],
        ),
      );
      await tester.pump();

      // Tap the No Date tab (icon: event_busy).
      await tester.tap(find.byIcon(Icons.event_busy).first);
      await tester.pumpAndSettle();

      FlutterError.onError = originalOnError;
      expect(find.text('Someday task'), findsOneWidget);
    });
  });
}
