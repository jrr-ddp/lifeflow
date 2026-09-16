import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lifeflow/features/tasks/manage_recurring_tasks_screen.dart';
import 'package:lifeflow/features/tasks/manage_recurring_tasks_controller.dart';
import 'package:lifeflow/features/dashboard/dashboard_conroller.dart';
import 'helpers/test_helpers.dart';

void main() {
  group('ManageRecurringTasksScreen', () {
    testWidgets('renders without crashing', (tester) async {
      await tester.pumpWidget(
        testApp(
          const ManageRecurringTasksScreen(),
          overrides: [manageRecurringTasksOverride(ManageRecurringTasksState())],
        ),
      );
      await tester.pump();
      expect(find.byType(ManageRecurringTasksScreen), findsOneWidget);
    });

    testWidgets('Active and Paused tab badges reflect counts', (tester) async {
      final active1 = makeTask(title: 'Active 1', isRecurring: true, seriesId: 's1');
      final active2 = makeTask(title: 'Active 2', isRecurring: true, seriesId: 's2');
      final paused1 = makeTask(
        title: 'Paused 1',
        isRecurring: true,
        seriesId: 's3',
        isSeriesPaused: true,
      );

      await tester.pumpWidget(
        testApp(
          const ManageRecurringTasksScreen(),
          overrides: [
            manageRecurringTasksOverride(
              ManageRecurringTasksState(series: [active1, active2, paused1]),
            ),
          ],
        ),
      );
      await tester.pump();

      // Badge counts: 2 active, 1 paused.
      expect(find.text('2'), findsOneWidget);
      expect(find.text('1'), findsOneWidget);
      expect(find.text('Active 1'), findsOneWidget);
      expect(find.text('Active 2'), findsOneWidget);
    });

    testWidgets('switching to Paused tab shows paused series', (tester) async {
      final active = makeTask(title: 'Active Series', isRecurring: true, seriesId: 's1');
      final paused = makeTask(
        title: 'Paused Series',
        isRecurring: true,
        seriesId: 's2',
        isSeriesPaused: true,
      );

      await tester.pumpWidget(
        testApp(
          const ManageRecurringTasksScreen(),
          overrides: [
            manageRecurringTasksOverride(
              ManageRecurringTasksState(series: [active, paused]),
            ),
          ],
        ),
      );
      await tester.pump();

      expect(find.text('Paused Series'), findsNothing);
      await tester.tap(find.text('Paused'));
      await tester.pumpAndSettle();
      expect(find.text('Paused Series'), findsOneWidget);
      expect(find.text('Active Series'), findsNothing);
    });

    testWidgets('shows loading indicator when isLoading', (tester) async {
      await tester.pumpWidget(
        testApp(
          const ManageRecurringTasksScreen(),
          overrides: [
            manageRecurringTasksOverride(ManageRecurringTasksState(isLoading: true)),
          ],
        ),
      );
      await tester.pump();
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
    });

    // A "dead" series (isCompleted true) that was never explicitly paused has no
    // pending occurrence and none would be generated on resume, so its switch
    // must be disabled (onChanged == null). A paused series is always resumable,
    // so its switch stays enabled even though it's also "completed" (the last
    // occurrence before pausing).
    testWidgets('switch is disabled for a dead, never-paused series', (tester) async {
      final dead = makeTask(
        title: 'Dead Series',
        isRecurring: true,
        seriesId: 's1',
        isCompleted: true,
        isSeriesPaused: false,
      );

      await tester.pumpWidget(
        testApp(
          const ManageRecurringTasksScreen(),
          overrides: [
            manageRecurringTasksOverride(ManageRecurringTasksState(series: [dead])),
          ],
        ),
      );
      await tester.pump();

      // value == !isSeriesPaused, so a dead-but-never-paused series still shows
      // "on" (it was never toggled off) — but onChanged is null, disabling it.
      final switchWidget = tester.widget<Switch>(find.byType(Switch));
      expect(switchWidget.value, isTrue);
      expect(switchWidget.onChanged, isNull);
    });

    testWidgets('switch is enabled for a paused series (resumable)', (tester) async {
      final paused = makeTask(
        title: 'Paused Series',
        isRecurring: true,
        seriesId: 's1',
        isCompleted: true,
        isSeriesPaused: true,
      );

      await tester.pumpWidget(
        testApp(
          const ManageRecurringTasksScreen(),
          overrides: [
            manageRecurringTasksOverride(
              ManageRecurringTasksState(series: [paused]),
            ),
          ],
        ),
      );
      await tester.pump();
      // Paused series live on the Paused tab.
      await tester.tap(find.text('Paused'));
      await tester.pumpAndSettle();

      final switchWidget = tester.widget<Switch>(find.byType(Switch));
      expect(switchWidget.value, isFalse); // !isSeriesPaused
      expect(switchWidget.onChanged, isNotNull);
    });

    testWidgets('switch is enabled for a live active series', (tester) async {
      final active = makeTask(
        title: 'Active Series',
        isRecurring: true,
        seriesId: 's1',
        isCompleted: false,
        isSeriesPaused: false,
      );

      await tester.pumpWidget(
        testApp(
          const ManageRecurringTasksScreen(),
          overrides: [
            manageRecurringTasksOverride(ManageRecurringTasksState(series: [active])),
          ],
        ),
      );
      await tester.pump();

      final switchWidget = tester.widget<Switch>(find.byType(Switch));
      expect(switchWidget.value, isTrue);
      expect(switchWidget.onChanged, isNotNull);
    });

    testWidgets('tapping delete on a recurring task opens the three-way sheet',
        (tester) async {
      final recurring = makeTask(
        title: 'Recurring Task',
        isRecurring: true,
        seriesId: 's1',
        isCompleted: false,
      );

      await tester.pumpWidget(
        testApp(
          const ManageRecurringTasksScreen(),
          overrides: [
            manageRecurringTasksOverride(ManageRecurringTasksState(series: [recurring])),
            dashboardOverride(DashboardState()),
          ],
        ),
      );
      await tester.pump();

      await tester.tap(find.byIcon(Icons.delete_outline));
      await tester.pumpAndSettle();

      expect(find.text('This occurrence only'), findsOneWidget);
      expect(find.text('This and all future occurrences'), findsOneWidget);
      expect(find.text('Entire series (including history)'), findsOneWidget);
    });

    testWidgets(
        'tapping delete on a completed (non-recurring-active) task opens a simple confirm dialog',
        (tester) async {
      // A representative that is completed (isDead) is passed to the same
      // showTaskDeleteOptions helper; since isCompleted is true, the sheet
      // helper takes the simple-confirm-dialog branch instead of the 3-way sheet.
      final dead = makeTask(
        title: 'Dead Series',
        isRecurring: true,
        seriesId: 's1',
        isCompleted: true,
      );

      await tester.pumpWidget(
        testApp(
          const ManageRecurringTasksScreen(),
          overrides: [
            manageRecurringTasksOverride(ManageRecurringTasksState(series: [dead])),
            dashboardOverride(DashboardState()),
          ],
        ),
      );
      await tester.pump();

      await tester.tap(find.byIcon(Icons.delete_outline));
      await tester.pumpAndSettle();

      expect(find.text('Delete Task'), findsOneWidget);
      expect(find.text('Delete "Dead Series"?'), findsOneWidget);
      expect(find.text('This occurrence only'), findsNothing);
    });
  });
}
