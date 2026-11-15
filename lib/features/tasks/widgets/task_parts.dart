import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:lifeflow/app/theme/lifeflow_theme.dart';

import '../../../core/utils/task_skip_label.dart';
import '../../../core/widgets/card_kit.dart';
import '../../../core/widgets/motion.dart';
import '../../../data/models/task_item.dart';

// ─── Names, icons, colours ──────────────────────────────────────────────

IconData taskTypeIcon(TaskType t) {
  switch (t) {
    case TaskType.personal:
      return Icons.person_outline_rounded;
    case TaskType.work:
      return Icons.work_outline_rounded;
    case TaskType.shopping:
      return Icons.shopping_cart_outlined;
    case TaskType.health:
      return Icons.favorite_outline_rounded;
    case TaskType.birthday:
      return Icons.cake_outlined;
    case TaskType.appointment:
      return Icons.event_outlined;
    case TaskType.financial:
      return Icons.account_balance_wallet_outlined;
    case TaskType.custom:
      return Icons.label_outline_rounded;
  }
}

String taskTypeName(TaskType t) {
  switch (t) {
    case TaskType.personal:
      return 'Personal';
    case TaskType.work:
      return 'Work';
    case TaskType.shopping:
      return 'Shopping';
    case TaskType.health:
      return 'Health';
    case TaskType.birthday:
      return 'Birthday';
    case TaskType.appointment:
      return 'Appointment';
    case TaskType.financial:
      return 'Financial';
    case TaskType.custom:
      return 'Custom';
  }
}

/// Each task type has its own colour, used for its icon everywhere.
Color taskTypeColor(TaskType t) {
  switch (t) {
    case TaskType.personal:
      return const Color(0xFF6366F1);
    case TaskType.work:
      return const Color(0xFF0EA5E9);
    case TaskType.shopping:
      return const Color(0xFFF59E0B);
    case TaskType.health:
      return const Color(0xFFEC4899);
    case TaskType.birthday:
      return const Color(0xFFA855F7);
    case TaskType.appointment:
      return const Color(0xFF14B8A6);
    case TaskType.financial:
      return const Color(0xFF22C55E);
    case TaskType.custom:
      return const Color(0xFF64748B);
  }
}

IconData taskPriorityIcon(TaskPriority p) {
  switch (p) {
    case TaskPriority.low:
      return Icons.keyboard_double_arrow_down_rounded;
    case TaskPriority.medium:
      return Icons.drag_handle_rounded;
    case TaskPriority.high:
      return Icons.keyboard_double_arrow_up_rounded;
    case TaskPriority.urgent:
      return Icons.priority_high_rounded;
  }
}

String taskPriorityName(TaskPriority p) {
  switch (p) {
    case TaskPriority.low:
      return 'Low';
    case TaskPriority.medium:
      return 'Medium';
    case TaskPriority.high:
      return 'High';
    case TaskPriority.urgent:
      return 'Urgent';
  }
}

Color taskPriorityColor(TaskPriority p) {
  switch (p) {
    case TaskPriority.low:
      return Colors.blueGrey;
    case TaskPriority.medium:
      return const Color(0xFFF59E0B);
    case TaskPriority.high:
      return const Color(0xFFF97316);
    case TaskPriority.urgent:
      return const Color(0xFFEF4444);
  }
}

String taskRepeatName(TaskItem t) {
  final n = t.recurrenceInterval;
  switch (t.recurrenceType) {
    case RecurrenceType.daily:
      return n > 1 ? 'Every $n days' : 'Daily';
    case RecurrenceType.weekly:
      return n > 1 ? 'Every $n weeks' : 'Weekly';
    case RecurrenceType.biweekly:
      return 'Every 2 weeks';
    case RecurrenceType.monthly:
      return n > 1 ? 'Every $n months' : 'Monthly';
    case RecurrenceType.yearly:
      return 'Yearly';
  }
}

// ─── Dates ──────────────────────────────────────────────────────────────

DateTime _day(DateTime d) => DateTime(d.year, d.month, d.day);

/// True when a due date carries a real time (not just midnight).
bool taskHasTime(DateTime d) => d.hour != 0 || d.minute != 0;

/// How a task's "when" looks on its row.
enum TaskTone { calm, now, late, done, skipped }

Color taskToneColor(BuildContext context, TaskTone tone) {
  final isDark = Theme.of(context).brightness == Brightness.dark;
  switch (tone) {
    case TaskTone.calm:
      return Theme.of(context).textTheme.bodySmall?.color ?? Colors.grey;
    case TaskTone.now:
      return LifeFlowPalette.brandEndOf(context);
    case TaskTone.late:
      return isDark ? LifeFlowPalette.darkDanger : LifeFlowPalette.lightDanger;
    case TaskTone.done:
      return isDark
          ? LifeFlowPalette.darkSuccess
          : LifeFlowPalette.lightSuccess;
    case TaskTone.skipped:
      return isDark
          ? LifeFlowPalette.darkWarning
          : LifeFlowPalette.lightWarning;
  }
}

/// The short "when" text on a row: "3:30 PM", "Tomorrow", "Fri 21 Nov",
/// "2 days late", "Done 12 Nov", or null when there is nothing to say.
(String, TaskTone)? taskWhenLabel(TaskItem t, DateTime now) {
  if (t.isCompleted) {
    final at = t.completedAt;
    if (t.isSkipped) return (t.skippedBadge, TaskTone.skipped);
    if (at == null) return ('Done', TaskTone.done);
    final days = _day(now).difference(_day(at)).inDays;
    final when = days == 0
        ? 'today'
        : days == 1
        ? 'yesterday'
        : DateFormat('d MMM').format(at);
    return ('Done $when', TaskTone.done);
  }
  final due = t.dueDate;
  if (due == null) return null;
  final days = _day(due).difference(_day(now)).inDays;
  if (days < 0 && !t.isReminderOnly) {
    final late = -days;
    return (late == 1 ? 'Yesterday' : '$late days late', TaskTone.late);
  }
  if (days == 0) {
    if (taskHasTime(due)) {
      final passed = due.isBefore(now);
      return (
        DateFormat('h:mm a').format(due),
        passed && !t.isReminderOnly ? TaskTone.late : TaskTone.now,
      );
    }
    return ('Today', TaskTone.now);
  }
  final time = taskHasTime(due) ? ' · ${DateFormat('h:mm a').format(due)}' : '';
  if (days == 1) return ('Tomorrow$time', TaskTone.calm);
  if (days < 7) return ('${DateFormat('EEE').format(due)}$time', TaskTone.calm);
  return (DateFormat('EEE d MMM').format(due), TaskTone.calm);
}

/// Today's tasks by part of the day.
List<(String, List<TaskItem>)> groupTodayTasks(List<TaskItem> tasks) {
  final buckets = <String, List<TaskItem>>{
    'Any time today': [],
    'Morning': [],
    'Afternoon': [],
    'Evening': [],
  };
  for (final t in tasks) {
    final d = t.dueDate;
    if (d == null || !taskHasTime(d)) {
      buckets['Any time today']!.add(t);
    } else if (d.hour < 12) {
      buckets['Morning']!.add(t);
    } else if (d.hour < 17) {
      buckets['Afternoon']!.add(t);
    } else {
      buckets['Evening']!.add(t);
    }
  }
  return [
    for (final e in buckets.entries)
      if (e.value.isNotEmpty) (e.key, e.value),
  ];
}

/// Upcoming tasks: Tomorrow, then one section per day this week, then
/// Next week, then one per month. Input should be soonest first.
List<(String, List<TaskItem>)> groupUpcomingTasks(
  List<TaskItem> tasks,
  DateTime now,
) {
  final today = _day(now);
  String keyFor(TaskItem t) {
    final d = _day(t.dueDate ?? now);
    final days = d.difference(today).inDays;
    if (days <= 1) return 'Tomorrow';
    if (days < 7) return DateFormat('EEEE, d MMM').format(d);
    if (days < 14) return 'Next week';
    return d.year == now.year
        ? DateFormat('MMMM').format(d)
        : DateFormat('MMMM y').format(d);
  }

  return _runs(tasks, keyFor);
}

/// Overdue tasks: Yesterday, This week, Older.
List<(String, List<TaskItem>)> groupOverdueTasks(
  List<TaskItem> tasks,
  DateTime now,
) {
  final today = _day(now);
  String keyFor(TaskItem t) {
    final late = today.difference(_day(t.dueDate ?? now)).inDays;
    if (late <= 1) return 'Yesterday';
    if (late <= 7) return 'Earlier this week';
    return 'Older';
  }

  final sorted = [...tasks]
    ..sort((a, b) => (b.dueDate ?? now).compareTo(a.dueDate ?? now));
  return _runs(sorted, keyFor);
}

/// Completed tasks by the day they were done (newest first).
List<(String, List<TaskItem>)> groupCompletedTasks(
  List<TaskItem> tasks,
  DateTime now,
) {
  final today = _day(now);
  String keyFor(TaskItem t) {
    final at = t.completedAt;
    if (at == null) return 'Earlier';
    final days = today.difference(_day(at)).inDays;
    if (days == 0) return 'Today';
    if (days == 1) return 'Yesterday';
    return DateFormat(
      at.year == now.year ? 'EEE, d MMM' : 'EEE, d MMM y',
    ).format(at);
  }

  return _runs(tasks, keyFor);
}

List<(String, List<TaskItem>)> _runs(
  List<TaskItem> tasks,
  String Function(TaskItem) keyFor,
) {
  final out = <(String, List<TaskItem>)>[];
  for (final t in tasks) {
    final key = keyFor(t);
    if (out.isNotEmpty && out.last.$1 == key) {
      out.last.$2.add(t);
    } else {
      out.add((key, [t]));
    }
  }
  return out;
}

/// Days in a row (ending today or yesterday) with at least one task done.
int taskDoneStreak(Iterable<TaskItem> tasks, DateTime now) {
  final days = <DateTime>{
    for (final t in tasks)
      if (t.isCompleted && !t.isSkipped && t.completedAt != null)
        _day(t.completedAt!),
  };
  var day = _day(now);
  if (!days.contains(day)) day = day.subtract(const Duration(days: 1));
  var streak = 0;
  while (days.contains(day)) {
    streak++;
    day = day.subtract(const Duration(days: 1));
  }
  return streak;
}

// ─── Widgets ────────────────────────────────────────────────────────────

/// Compact card at the top of a Tasks tab: a ring or big number on the
/// left, a title and a line or two of facts on the right.
class TasksHero extends StatelessWidget {
  final String label;
  final String title;
  final String? subtitle;
  final Color tone;

  /// 0–1 fills a progress ring; null shows [bigText] in a circle instead.
  final double? progress;
  final String bigText;
  final LifeFlowScreenColors colors;
  final Widget? bottom;

  const TasksHero({
    super.key,
    required this.label,
    required this.title,
    required this.tone,
    required this.bigText,
    required this.colors,
    this.subtitle,
    this.progress,
    this.bottom,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Container(
      decoration: lifeCardDecoration(context, colors.card),
      clipBehavior: Clip.antiAlias,
      child: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              tone.withValues(alpha: isDark ? 0.16 : 0.09),
              tone.withValues(alpha: 0),
            ],
          ),
        ),
        padding: const EdgeInsets.fromLTRB(12, 10, 14, 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                SizedBox(
                  width: 52,
                  height: 52,
                  child: _Ring(progress: progress, tone: tone, text: bigText),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        label.toUpperCase(),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall?.copyWith(
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.8,
                          fontSize: 11,
                        ),
                      ),
                      const SizedBox(height: 1),
                      Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      if (subtitle != null)
                        Text(
                          subtitle!,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodySmall?.copyWith(
                            fontSize: 11.5,
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
            if (bottom != null) ...[const SizedBox(height: 8), bottom!],
          ],
        ),
      ),
    );
  }
}

class _Ring extends StatelessWidget {
  final double? progress;
  final Color tone;
  final String text;

  const _Ring({required this.progress, required this.tone, required this.text});

  @override
  Widget build(BuildContext context) {
    final track = tone.withValues(alpha: 0.15);
    final label = FittedBox(
      fit: BoxFit.scaleDown,
      child: Padding(
        padding: const EdgeInsets.all(6),
        child: Text(
          text,
          style: TextStyle(
            color: tone,
            fontSize: 15,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
    );
    if (progress == null) {
      return Container(
        decoration: BoxDecoration(color: track, shape: BoxShape.circle),
        alignment: Alignment.center,
        child: label,
      );
    }
    return GrowIn(
      builder: (context, p) => TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: progress! * p),
        duration: LifeFlowMotion.enabled(context)
            ? const Duration(milliseconds: 900)
            : Duration.zero,
        curve: Curves.easeOutCubic,
        builder: (context, v, _) => CustomPaint(
          painter: _RingPainter(value: v, color: tone, track: track),
          child: Center(child: label),
        ),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  final double value;
  final Color color;
  final Color track;

  _RingPainter({required this.value, required this.color, required this.track});

  @override
  void paint(Canvas canvas, Size size) {
    const stroke = 5.0;
    final rect = Offset.zero & size;
    final r = rect.deflate(stroke / 2);
    final base = Paint()
      ..color = track
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke;
    canvas.drawArc(r, 0, math.pi * 2, false, base);
    if (value <= 0) return;
    final fg = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = stroke;
    canvas.drawArc(r, -math.pi / 2, math.pi * 2 * value.clamp(0, 1), false, fg);
  }

  @override
  bool shouldRepaint(_RingPainter old) =>
      old.value != value || old.color != color || old.track != track;
}

/// The next 7 days as small columns with a dot per task (Upcoming hero).
class TaskWeekStrip extends StatelessWidget {
  final List<TaskItem> tasks;
  final DateTime now;
  final Color tone;

  const TaskWeekStrip({
    super.key,
    required this.tasks,
    required this.now,
    required this.tone,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final start = _day(now).add(const Duration(days: 1));
    final counts = List<int>.filled(7, 0);
    for (final t in tasks) {
      final d = t.dueDate;
      if (d == null) continue;
      final i = _day(d).difference(start).inDays;
      if (i >= 0 && i < 7) counts[i]++;
    }
    return Row(
      children: [
        for (var i = 0; i < 7; i++)
          Expanded(
            child: Column(
              children: [
                Text(
                  DateFormat('E').format(start.add(Duration(days: i)))[0],
                  style: theme.textTheme.bodySmall?.copyWith(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 3),
                AnimatedContainer(
                  duration: const Duration(milliseconds: 300),
                  width: 24,
                  height: 22,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: counts[i] == 0
                        ? theme.colorScheme.onSurface.withValues(alpha: 0.05)
                        : tone.withValues(
                            alpha: (0.18 + counts[i] * 0.12).clamp(0, 0.9),
                          ),
                    borderRadius: BorderRadius.circular(7),
                  ),
                  child: Text(
                    counts[i] == 0 ? '' : '${counts[i]}',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      color: counts[i] >= 4 ? Colors.white : tone,
                    ),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

/// One section of tasks as a card: title and count on top, rows split by
/// thin lines.
class TaskGroupCard extends StatelessWidget {
  final String title;
  final List<TaskItem> tasks;
  final Widget Function(TaskItem t) rowBuilder;
  final Color? titleColor;
  final LifeFlowScreenColors colors;

  const TaskGroupCard({
    super.key,
    required this.title,
    required this.tasks,
    required this.rowBuilder,
    required this.colors,
    this.titleColor,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      decoration: lifeCardDecoration(context, colors.card),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 10, 14, 4),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.labelLarge?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: titleColor,
                    ),
                  ),
                ),
                Text(
                  '${tasks.length}',
                  style: theme.textTheme.bodySmall?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
          for (final (i, t) in tasks.indexed) ...[
            if (i > 0)
              Divider(
                height: 1,
                indent: 60,
                endIndent: 14,
                color: theme.dividerColor.withValues(alpha: 0.7),
              ),
            rowBuilder(t),
          ],
          const SizedBox(height: 4),
        ],
      ),
    );
  }
}

/// A task row: round tick (or bell for reminders), title, a meta line with
/// type, when, repeat, reminders and sub-task progress, and a priority flag.
class TaskRow extends StatelessWidget {
  final TaskItem task;
  final DateTime now;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;
  final VoidCallback? onToggle;
  final Color background;

  const TaskRow({
    super.key,
    required this.task,
    required this.now,
    required this.onTap,
    required this.background,
    this.onToggle,
    this.onLongPress,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final t = task;
    final muted = theme.textTheme.bodySmall?.color ?? Colors.grey;
    final typeColor = taskTypeColor(t.taskType);
    final when = taskWhenLabel(t, now);
    final whenColor = when == null ? muted : taskToneColor(context, when.$2);
    final done = t.isCompleted;
    final subDone = t.subTasks.where((s) => s.isCompleted).length;
    final showPriority =
        !done &&
        (t.priority == TaskPriority.high || t.priority == TaskPriority.urgent);

    final meta = <Widget>[
      Icon(taskTypeIcon(t.taskType), size: 12.5, color: typeColor),
      const SizedBox(width: 3),
      Flexible(
        child: Text(
          taskTypeName(t.taskType),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: theme.textTheme.bodySmall?.copyWith(fontSize: 11.5),
        ),
      ),
      if (when != null) ...[
        _dot(muted),
        Flexible(
          child: Text(
            when.$1,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.bodySmall?.copyWith(
              fontSize: 11.5,
              color: whenColor,
              fontWeight: when.$2 == TaskTone.calm
                  ? FontWeight.w500
                  : FontWeight.w800,
            ),
          ),
        ),
      ],
      if (t.isRecurring) ...[
        const SizedBox(width: 6),
        Icon(Icons.autorenew_rounded, size: 13, color: muted),
      ],
      if (t.reminderTimes.isNotEmpty && !done) ...[
        const SizedBox(width: 5),
        Icon(Icons.alarm_rounded, size: 13, color: muted),
      ],
    ];

    return Material(
      color: background,
      child: InkWell(
        onTap: onTap,
        onLongPress: onLongPress,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(6, 6, 12, 6),
          child: Row(
            children: [
              _TaskCheck(task: t, onToggle: onToggle),
              const SizedBox(width: 6),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      AnimatedDefaultTextStyle(
                        duration: const Duration(milliseconds: 250),
                        style: (theme.textTheme.titleSmall ?? const TextStyle())
                            .copyWith(
                              fontWeight: FontWeight.w700,
                              color: done ? muted : null,
                              decoration: done
                                  ? TextDecoration.lineThrough
                                  : null,
                            ),
                        child: Text(
                          t.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Row(children: meta),
                      if (t.subTasks.isNotEmpty) ...[
                        const SizedBox(height: 5),
                        Row(
                          children: [
                            Expanded(
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(4),
                                child: LinearProgressIndicator(
                                  value: subDone / t.subTasks.length,
                                  minHeight: 4,
                                  color: typeColor,
                                  backgroundColor: typeColor.withValues(
                                    alpha: 0.14,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              '$subDone/${t.subTasks.length}',
                              style: theme.textTheme.bodySmall?.copyWith(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              if (showPriority) ...[
                const SizedBox(width: 8),
                _PriorityFlag(priority: t.priority),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _dot(Color c) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 5),
    child: Container(
      width: 3,
      height: 3,
      decoration: BoxDecoration(color: c, shape: BoxShape.circle),
    ),
  );
}

class _PriorityFlag extends StatelessWidget {
  final TaskPriority priority;

  const _PriorityFlag({required this.priority});

  @override
  Widget build(BuildContext context) {
    final c = taskPriorityColor(priority);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: c.withValues(alpha: 0.13),
        borderRadius: BorderRadius.circular(99),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.flag_rounded, size: 12, color: c),
          const SizedBox(width: 2),
          Text(
            taskPriorityName(priority),
            style: TextStyle(
              color: c,
              fontSize: 10.5,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}

/// Round tick on the left of a row: fills in green with a pop when done;
/// a bell for reminder-only tasks; a skip arrow for skipped ones. The ring
/// takes the priority colour so urgent tasks stand out.
class _TaskCheck extends StatelessWidget {
  final TaskItem task;
  final VoidCallback? onToggle;

  const _TaskCheck({required this.task, required this.onToggle});

  @override
  Widget build(BuildContext context) {
    final t = task;
    final done = t.isCompleted && !t.isSkipped;
    final green = taskToneColor(context, TaskTone.done);
    final ring = t.priority == TaskPriority.low
        ? (Theme.of(context).textTheme.bodySmall?.color ?? Colors.grey)
              .withValues(alpha: 0.6)
        : taskPriorityColor(t.priority);

    Widget child;
    if (t.isSkipped) {
      final amber = taskToneColor(context, TaskTone.skipped);
      child = Container(
        width: 26,
        height: 26,
        decoration: BoxDecoration(
          color: amber.withValues(alpha: 0.15),
          shape: BoxShape.circle,
        ),
        child: Icon(Icons.skip_next_rounded, size: 17, color: amber),
      );
    } else if (t.isReminderOnly && !t.isCompleted) {
      final brand = LifeFlowPalette.brandEndOf(context);
      child = Container(
        width: 26,
        height: 26,
        decoration: BoxDecoration(
          color: brand.withValues(alpha: 0.13),
          shape: BoxShape.circle,
        ),
        child: Icon(Icons.notifications_active_rounded, size: 15, color: brand),
      );
    } else {
      child = AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutBack,
        width: 24,
        height: 24,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: done ? green : Colors.transparent,
          border: Border.all(color: done ? green : ring, width: 2),
        ),
        child: AnimatedScale(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutBack,
          scale: done ? 1 : 0,
          child: const Icon(Icons.check_rounded, size: 16, color: Colors.white),
        ),
      );
    }

    return Semantics(
      button: onToggle != null,
      checked: done,
      label: done ? 'Mark not done' : 'Mark done',
      excludeSemantics: true,
      child: Pressable(
        pressedScale: 0.85,
        child: InkResponse(
          radius: 22,
          onTap: onToggle == null
              ? null
              : () {
                  HapticFeedback.mediumImpact();
                  onToggle!();
                },
          child: SizedBox(width: 44, height: 44, child: Center(child: child)),
        ),
      ),
    );
  }
}

/// Top of a task's details pop-up: type icon, title and small pills.
class TaskDetailHero extends StatelessWidget {
  final TaskItem task;
  final DateTime now;

  const TaskDetailHero({super.key, required this.task, required this.now});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final t = task;
    final typeColor = taskTypeColor(t.taskType);
    final when = taskWhenLabel(t, now);
    final pColor = taskPriorityColor(t.priority);

    Widget pill(IconData icon, String text, Color c) => Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: c.withValues(alpha: 0.13),
        borderRadius: BorderRadius.circular(99),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: c),
          const SizedBox(width: 4),
          Text(
            text,
            style: TextStyle(
              color: c,
              fontSize: 11,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );

    return Column(
      children: [
        Container(
          width: 64,
          height: 64,
          decoration: BoxDecoration(
            color: typeColor.withValues(alpha: 0.15),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Icon(
            t.isReminderOnly
                ? Icons.notifications_active_rounded
                : taskTypeIcon(t.taskType),
            color: typeColor,
            size: 30,
          ),
        ),
        const SizedBox(height: 10),
        Text(
          t.title,
          textAlign: TextAlign.center,
          maxLines: 3,
          overflow: TextOverflow.ellipsis,
          style: theme.textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.w800,
            decoration: t.isCompleted && !t.isSkipped
                ? TextDecoration.lineThrough
                : null,
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: 6,
          runSpacing: 6,
          children: [
            if (when != null)
              pill(
                when.$2 == TaskTone.done
                    ? Icons.task_alt_rounded
                    : Icons.schedule_rounded,
                when.$1,
                when.$2 == TaskTone.calm
                    ? LifeFlowPalette.brandEndOf(context)
                    : taskToneColor(context, when.$2),
              ),
            pill(taskTypeIcon(t.taskType), taskTypeName(t.taskType), typeColor),
            if (t.priority != TaskPriority.low)
              pill(Icons.flag_rounded, taskPriorityName(t.priority), pColor),
            if (t.isReminderOnly)
              pill(
                Icons.notifications_rounded,
                'Reminder',
                LifeFlowPalette.brandEndOf(context),
              ),
          ],
        ),
      ],
    );
  }
}

/// A big option in a choice pop-up (skip / edit series): icon tile, title,
/// explanation, chevron.
class SheetChoiceTile extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const SheetChoiceTile({
    super.key,
    required this.icon,
    required this.color,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Pressable(
        child: Material(
          color: color.withValues(alpha: isDark ? 0.10 : 0.06),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: BorderSide(color: color.withValues(alpha: 0.2)),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: () {
              HapticFeedback.selectionClick();
              onTap();
            },
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 12, 8, 12),
              child: Row(
                children: [
                  CardIconTile(icon: icon, color: color),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(subtitle, style: theme.textTheme.bodySmall),
                      ],
                    ),
                  ),
                  Icon(
                    Icons.chevron_right_rounded,
                    color: theme.textTheme.bodySmall?.color,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Friendly message when a Tasks tab has nothing to show.
class TasksEmptyState extends StatelessWidget {
  final IconData icon;
  final Color tone;
  final String title;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  const TasksEmptyState({
    super.key,
    required this.icon,
    required this.tone,
    required this.title,
    required this.message,
    this.actionLabel,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.all(28),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          EntranceMotion(
            style: EntranceStyle.pop,
            child: Container(
              width: 76,
              height: 76,
              decoration: BoxDecoration(
                color: tone.withValues(alpha: 0.12),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: 36, color: tone),
            ),
          ),
          const SizedBox(height: 14),
          Text(
            title,
            textAlign: TextAlign.center,
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            message,
            textAlign: TextAlign.center,
            style: theme.textTheme.bodySmall,
          ),
          if (onAction != null) ...[
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: onAction,
              icon: const Icon(Icons.add_rounded),
              label: Text(actionLabel ?? 'Add task'),
            ),
          ],
        ],
      ),
    );
  }
}

/// Live preview at the top of the task form: the row as it will look, and
/// pills for when, repeat, reminders and sub-tasks.
class TaskPreviewCard extends StatelessWidget {
  final String title;
  final TaskType type;
  final TaskPriority priority;
  final DateTime? dueDate;
  final bool isReminderOnly;
  final String? repeat;
  final int reminders;
  final int subTasks;
  final LifeFlowScreenColors colors;

  const TaskPreviewCard({
    super.key,
    required this.title,
    required this.type,
    required this.priority,
    required this.dueDate,
    required this.isReminderOnly,
    required this.repeat,
    required this.reminders,
    required this.subTasks,
    required this.colors,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final typeColor = taskTypeColor(type);
    final now = DateTime.now();

    Widget pill(IconData icon, String text) => Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: theme.colorScheme.onSurface.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(99),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: theme.textTheme.bodySmall?.color),
          const SizedBox(width: 5),
          Flexible(
            child: Text(
              text,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.bodySmall?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );

    return Container(
      decoration: lifeCardDecoration(context, colors.card),
      clipBehavior: Clip.antiAlias,
      child: Container(
        padding: const EdgeInsets.fromLTRB(14, 14, 14, 12),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              typeColor.withValues(alpha: isDark ? 0.16 : 0.09),
              typeColor.withValues(alpha: 0),
            ],
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'PREVIEW',
              style: theme.textTheme.bodySmall?.copyWith(
                fontWeight: FontWeight.w800,
                letterSpacing: 1.1,
                fontSize: 11,
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                AnimatedContainer(
                  duration: const Duration(milliseconds: 250),
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: typeColor.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(13),
                  ),
                  child: Icon(
                    isReminderOnly
                        ? Icons.notifications_active_rounded
                        : taskTypeIcon(type),
                    color: typeColor,
                    size: 22,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title.isEmpty ? 'What needs to be done?' : title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                          color: title.isEmpty
                              ? theme.textTheme.bodySmall?.color
                              : null,
                        ),
                      ),
                      Text(
                        [
                          taskTypeName(type),
                          if (isReminderOnly) 'Reminder',
                        ].join(' · '),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                if (priority == TaskPriority.high ||
                    priority == TaskPriority.urgent) ...[
                  const SizedBox(width: 8),
                  _PriorityFlag(priority: priority),
                ],
              ],
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                pill(
                  Icons.event_rounded,
                  dueDate == null
                      ? 'No date'
                      : [
                          DateFormat('EEE d MMM').format(dueDate!),
                          ?_relativeDay(dueDate!, now),
                        ].join(' · '),
                ),
                if (dueDate != null && taskHasTime(dueDate!))
                  pill(
                    Icons.schedule_rounded,
                    DateFormat('h:mm a').format(dueDate!),
                  ),
                if (repeat != null) pill(Icons.autorenew_rounded, repeat!),
                if (reminders > 0)
                  pill(
                    Icons.alarm_rounded,
                    '$reminders reminder${reminders == 1 ? '' : 's'}',
                  ),
                if (subTasks > 0)
                  pill(
                    Icons.checklist_rounded,
                    '$subTasks sub-task${subTasks == 1 ? '' : 's'}',
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// "Today", "Tomorrow", "in 5 days" (up to two weeks), else null.
String? _relativeDay(DateTime d, DateTime now) {
  final days = _day(d).difference(_day(now)).inDays;
  if (days == 0) return 'Today';
  if (days == 1) return 'Tomorrow';
  if (days > 1 && days <= 14) return 'in $days days';
  if (days < 0) return '${-days} ${days == -1 ? 'day' : 'days'} ago';
  return null;
}
