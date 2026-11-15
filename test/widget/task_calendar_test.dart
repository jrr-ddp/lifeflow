import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lifeflow/data/models/task_item.dart';
import 'package:lifeflow/features/tasks/task_calendar_screen.dart';
import 'package:lifeflow/features/tasks/tasks_controller.dart';

import 'helpers/test_helpers.dart';

void main() {
  setUpAll(loadRealisticFont);

  testWidgets('calendar shows today\'s tasks and fits small phones', (
    tester,
  ) async {
    final now = DateTime.now();
    final tasks = [
      makeTask(
        title: 'Dentist appointment',
        taskType: TaskType.appointment,
        dueDate: DateTime(now.year, now.month, now.day, 15),
      ),
      makeTask(
        title: 'Weekly gym session',
        taskType: TaskType.health,
        isRecurring: true,
        seriesId: 's1',
        dueDate: DateTime(now.year, now.month, now.day, 7),
      ),
      // Due yesterday, repeats daily → today shows a projected copy (a
      // stand-in task built by the calendar, which must be fully set up).
      makeTask(
        title: 'Daily vitamins',
        taskType: TaskType.health,
        isRecurring: true,
        seriesId: 's2',
        recurrenceType: RecurrenceType.daily,
        dueDate: DateTime(now.year, now.month, now.day - 1, 8),
      ),
      makeTask(
        title: 'Done already',
        isCompleted: true,
        completedAt: now,
        dueDate: DateTime(now.year, now.month, now.day),
      ),
    ];

    for (final size in [const Size(320, 640), const Size(411, 860)]) {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      await tester.pumpWidget(
        testApp(
          const TaskCalendarScreen(),
          overrides: [tasksOverride(TasksState(tasks: tasks))],
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: '$size');
      expect(find.text('Calendar'), findsOneWidget);
      expect(find.text('Dentist appointment'), findsOneWidget);
      expect(find.text('Weekly gym session'), findsOneWidget);
      expect(find.text('Daily vitamins'), findsOneWidget);
    }
    addTearDown(tester.view.reset);
  });
}
