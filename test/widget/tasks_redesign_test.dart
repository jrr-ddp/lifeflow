import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lifeflow/app/theme/lifeflow_theme.dart';
import 'package:lifeflow/data/models/task_item.dart';
import 'package:lifeflow/features/tasks/widgets/task_parts.dart';

import 'helpers/test_helpers.dart';

TaskItem _task(
  String title, {
  DateTime? due,
  bool done = false,
  DateTime? completedAt,
  bool skipped = false,
  bool reminderOnly = false,
  TaskPriority priority = TaskPriority.medium,
  List<SubTask> subTasks = const [],
}) => TaskItem()
  ..title = title
  ..dueDate = due
  ..isCompleted = done
  ..completedAt = completedAt
  ..isSkipped = skipped
  ..isReminderOnly = reminderOnly
  ..priority = priority
  ..subTasks = subTasks
  ..createdAt = DateTime(2026, 1, 1);

Widget _host(Widget child, {double width = 411, double textScale = 1}) =>
    MaterialApp(
      theme: LifeFlowTheme.lightTheme,
      home: MediaQuery(
        data: MediaQueryData(
          size: Size(width, 1200),
          textScaler: TextScaler.linear(textScale),
        ),
        child: Scaffold(
          body: SingleChildScrollView(
            child: Center(
              child: SizedBox(width: width - 32, child: child),
            ),
          ),
        ),
      ),
    );

void main() {
  setUpAll(loadRealisticFont);
  final now = DateTime(2026, 11, 14, 10); // Saturday
  final colors = LifeFlowPalette.tasksLight;

  group('helpers', () {
    test('when labels', () {
      expect(taskWhenLabel(_task('a'), now), isNull);
      expect(taskWhenLabel(_task('a', due: DateTime(2026, 11, 14)), now), (
        'Today',
        TaskTone.now,
      ));
      expect(
        taskWhenLabel(_task('a', due: DateTime(2026, 11, 14, 15, 30)), now),
        ('3:30 PM', TaskTone.now),
      );
      expect(
        taskWhenLabel(_task('a', due: DateTime(2026, 11, 14, 8)), now)!.$2,
        TaskTone.late,
      );
      expect(
        taskWhenLabel(_task('a', due: DateTime(2026, 11, 15)), now)!.$1,
        'Tomorrow',
      );
      expect(
        taskWhenLabel(_task('a', due: DateTime(2026, 11, 18)), now)!.$1,
        'Wed',
      );
      expect(
        taskWhenLabel(_task('a', due: DateTime(2026, 11, 30)), now)!.$1,
        'Mon 30 Nov',
      );
      expect(taskWhenLabel(_task('a', due: DateTime(2026, 11, 10)), now), (
        '4 days late',
        TaskTone.late,
      ));
      expect(
        taskWhenLabel(
          _task('a', done: true, completedAt: DateTime(2026, 11, 14, 9)),
          now,
        ),
        ('Done today', TaskTone.done),
      );
      expect(
        taskWhenLabel(
          _task(
            'a',
            done: true,
            skipped: true,
            completedAt: DateTime(2026, 11, 13),
          ),
          now,
        )!.$2,
        TaskTone.skipped,
      );
    });

    test('today grouped by part of day', () {
      final groups = groupTodayTasks([
        _task('any', due: DateTime(2026, 11, 14)),
        _task('am', due: DateTime(2026, 11, 14, 9)),
        _task('pm', due: DateTime(2026, 11, 14, 14)),
        _task('eve', due: DateTime(2026, 11, 14, 19)),
      ]);
      expect(groups.map((g) => g.$1), [
        'Any time today',
        'Morning',
        'Afternoon',
        'Evening',
      ]);
    });

    test('upcoming, overdue and done sections', () {
      final up = groupUpcomingTasks([
        _task('a', due: DateTime(2026, 11, 15)),
        _task('b', due: DateTime(2026, 11, 17)),
        _task('c', due: DateTime(2026, 11, 17, 9)),
        _task('d', due: DateTime(2026, 11, 24)),
        _task('e', due: DateTime(2026, 12, 20)),
      ], now);
      expect(up.map((g) => g.$1), [
        'Tomorrow',
        'Tuesday, 17 Nov',
        'Next week',
        'December',
      ]);
      expect(up[1].$2.length, 2);

      final late = groupOverdueTasks([
        _task('old', due: DateTime(2026, 10, 1)),
        _task('y', due: DateTime(2026, 11, 13)),
        _task('w', due: DateTime(2026, 11, 10)),
      ], now);
      expect(late.map((g) => g.$1), [
        'Yesterday',
        'Earlier this week',
        'Older',
      ]);

      final done = groupCompletedTasks([
        _task('t', done: true, completedAt: DateTime(2026, 11, 14, 8)),
        _task('y', done: true, completedAt: DateTime(2026, 11, 13)),
        _task('o', done: true, completedAt: DateTime(2026, 11, 2)),
      ], now);
      expect(done.map((g) => g.$1), ['Today', 'Yesterday', 'Mon, 2 Nov']);
    });

    test('done streak counts back from today or yesterday', () {
      TaskItem d(int day) =>
          _task('x', done: true, completedAt: DateTime(2026, 11, day, 12));
      expect(taskDoneStreak([d(14), d(13), d(12), d(10)], now), 3);
      expect(taskDoneStreak([d(13), d(12)], now), 2);
      expect(taskDoneStreak([d(11)], now), 0);
      expect(
        taskDoneStreak([
          _task(
            's',
            done: true,
            skipped: true,
            completedAt: DateTime(2026, 11, 14),
          ),
        ], now),
        0,
      );
    });
  });

  testWidgets('tapping the round tick calls toggle', (tester) async {
    var toggled = 0;
    await tester.pumpWidget(
      _host(
        TaskRow(
          task: _task('Call mom', due: DateTime(2026, 11, 14, 15)),
          now: now,
          background: colors.card,
          onTap: () {},
          onToggle: () => toggled++,
        ),
      ),
    );
    expect(find.text('Call mom'), findsOneWidget);
    await tester.tapAt(
      tester.getTopLeft(find.byType(TaskRow)) + const Offset(28, 28),
    );
    await tester.pumpAndSettle();
    expect(toggled, 1);
  });

  testWidgets('task parts fit on small phones with large text', (tester) async {
    final long =
        _task(
            'Renew the Emirates ID and passport photos for the whole family',
            due: DateTime(2026, 11, 14, 16, 45),
            priority: TaskPriority.urgent,
            subTasks: [
              SubTask()
                ..uid = '1'
                ..title = 'Photos'
                ..isCompleted = true,
              SubTask()
                ..uid = '2'
                ..title = 'Forms',
            ],
          )
          ..isRecurring = true
          ..reminderTimes = [DateTime(2026, 11, 14, 9)]
          ..taskType = TaskType.appointment;

    for (final width in [320.0, 360.0]) {
      for (final scale in [1.0, 1.3]) {
        await tester.pumpWidget(
          _host(
            Column(
              children: [
                TasksHero(
                  label: 'Saturday, 14 November',
                  title: '12 of 15 done',
                  subtitle: 'Next: ${long.title} · 4:45 PM',
                  tone: Colors.blue,
                  progress: 0.8,
                  bigText: '80%',
                  colors: colors,
                  bottom: TaskWeekStrip(
                    tasks: [
                      long,
                      _task('b', due: DateTime(2026, 11, 16)),
                    ],
                    now: now,
                    tone: Colors.blue,
                  ),
                ),
                TaskGroupCard(
                  title: 'Afternoon',
                  tasks: [long, long],
                  colors: colors,
                  rowBuilder: (t) => TaskRow(
                    task: t,
                    now: now,
                    background: colors.card,
                    onTap: () {},
                    onToggle: () {},
                  ),
                ),
                TaskDetailHero(task: long, now: now),
                TaskPreviewCard(
                  title: long.title,
                  type: TaskType.appointment,
                  priority: TaskPriority.urgent,
                  dueDate: long.dueDate,
                  isReminderOnly: false,
                  repeat: 'Every 2 weeks on Mon, Wed, Fri',
                  reminders: 3,
                  subTasks: 4,
                  colors: colors,
                ),
                SheetChoiceTile(
                  icon: Icons.fast_forward_rounded,
                  color: Colors.deepOrange,
                  title: 'Catch up to today',
                  subtitle:
                      'Skip all missed occurrences — the next one is '
                      'the first from today on',
                  onTap: () {},
                ),
                const TasksEmptyState(
                  icon: Icons.inbox_outlined,
                  tone: Colors.grey,
                  title: 'No tasks without due dates',
                  message: 'Ideas and someday tasks without a date land here.',
                ),
              ],
            ),
            width: width,
            textScale: scale,
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: '$width @ $scale');
      }
    }
  });
}
