import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../app/theme/lifeflow_theme.dart';
import '../../core/widgets/card_kit.dart';
import '../../core/widgets/module_header.dart';
import '../../core/widgets/motion.dart';
import '../../core/widgets/swipeable_widgets.dart';
import '../../data/models/task_item.dart';
import 'widgets/task_parts.dart';
import '../dashboard/dashboard_conroller.dart';
import 'add_edit_task_screen.dart';
import 'recurring_task_delete_sheet.dart';
import 'tasks_controller.dart';

class TaskCalendarScreen extends ConsumerStatefulWidget {
  const TaskCalendarScreen({super.key});

  @override
  ConsumerState<TaskCalendarScreen> createState() => _TaskCalendarScreenState();
}

/// Lightweight projection of a recurring task onto a specific calendar date.
/// The [source] is the original stored TaskItem; [projectedDate] is the
/// computed future occurrence date (may differ from source.dueDate).
class _CalendarEntry {
  final TaskItem source;
  final DateTime projectedDate;
  final bool isProjected; // true = virtual future occurrence, not in DB

  const _CalendarEntry({
    required this.source,
    required this.projectedDate,
    this.isProjected = false,
  });

  TaskItem get task => source;
  bool get isCompleted => source.isCompleted && !isProjected;
}

class _TaskCalendarScreenState extends ConsumerState<TaskCalendarScreen> {
  late DateTime _focusedMonth;
  DateTime? _selectedDay;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _focusedMonth = DateTime(now.year, now.month, 1);
    _selectedDay = DateTime(now.year, now.month, now.day);
  }

  // ── Recurring projection helpers ──────────────────────────────────────────

  /// Returns projected occurrence dates for a recurring task within [year]/[month].
  List<DateTime> _projectRecurrenceInMonth(TaskItem task, int year, int month) {
    if (!task.isRecurring || task.dueDate == null) return [];

    final monthEnd = DateTime(year, month + 1, 0, 23, 59, 59);
    final taskDue = DateTime(
      task.dueDate!.year,
      task.dueDate!.month,
      task.dueDate!.day,
    );

    // ── Multi-day weekly: iterate every day of the month by weekday ──────────
    if (task.recurrenceType == RecurrenceType.weekly &&
        task.recurrenceDays.length > 1) {
      final results = <DateTime>[];
      final daysInMonth = DateTime(year, month + 1, 0).day;
      for (var d = 1; d <= daysInMonth; d++) {
        final date = DateTime(year, month, d);
        // Only project dates strictly after the stored task's due date
        if (!date.isAfter(taskDue)) continue;
        if (!task.recurrenceDays.contains(date.weekday)) continue;
        if (task.recurrenceEndDate != null &&
            date.isAfter(task.recurrenceEndDate!)) {
          break;
        }
        results.add(date);
      }
      return results;
    }

    // ── Standard recurrence ───────────────────────────────────────────────────
    final monthStart = DateTime(year, month, 1);
    final results = <DateTime>[];
    DateTime cursor = taskDue;
    int steps = 0;
    const maxSteps = 500;

    while (cursor.isBefore(monthEnd) && steps < maxSteps) {
      steps++;
      final next = _advance(
        cursor,
        task.recurrenceType,
        task.recurrenceInterval,
      );
      if (next == null) break;
      cursor = next;

      if (task.recurrenceEndDate != null &&
          cursor.isAfter(task.recurrenceEndDate!)) {
        break;
      }

      if (cursor.isAfter(monthStart.subtract(const Duration(days: 1))) &&
          cursor.isBefore(monthEnd.add(const Duration(days: 1)))) {
        if (cursor.year == year && cursor.month == month) {
          results.add(cursor);
        }
      }
    }
    return results;
  }

  DateTime? _advance(DateTime from, RecurrenceType type, int interval) {
    final safe = interval.clamp(1, 365);
    switch (type) {
      case RecurrenceType.daily:
        return from.add(Duration(days: safe));
      case RecurrenceType.weekly:
        return from.add(Duration(days: 7 * safe));
      case RecurrenceType.biweekly:
        return from.add(Duration(days: 14 * safe));
      case RecurrenceType.monthly:
        final rawMonth = from.month + safe;
        final targetYear = from.year + (rawMonth - 1) ~/ 12;
        final targetMonth = ((rawMonth - 1) % 12) + 1;
        final maxDay = DateTime(targetYear, targetMonth + 1, 0).day;
        return DateTime(targetYear, targetMonth, from.day.clamp(1, maxDay));
      case RecurrenceType.yearly:
        final targetYear = from.year + safe;
        final maxDay = DateTime(targetYear, from.month + 1, 0).day;
        return DateTime(targetYear, from.month, from.day.clamp(1, maxDay));
    }
  }

  // ── Entries (real + projected) for a given month ──────────────────────────

  /// All calendar entries (real stored tasks + projected recurring occurrences)
  /// for the currently focused month. Deduplicated by series+date (falling
  /// back to task id for non-recurring tasks or legacy rows with no series).
  List<_CalendarEntry> _entriesForMonth(int year, int month) {
    final entries = <_CalendarEntry>[];
    final seen = <String>{}; // "seriesOrTaskId_yyyy-mm-dd"

    final tasks = ref.watch(tasksProvider).tasks;
    for (final task in tasks) {
      if (task.dueDate == null) continue;
      final seriesKey = task.seriesId ?? 'row_${task.id}';
      final d = task.dueDate!;

      // Real stored task occurrence
      if (d.year == year && d.month == month) {
        final key = '${seriesKey}_${d.year}-${d.month}-${d.day}';
        if (seen.add(key)) {
          entries.add(_CalendarEntry(source: task, projectedDate: d));
        }
      }

      // Projected future occurrences (virtual — not yet in DB). A completed
      // task is a dead end — its live continuation (if any) is its own
      // separate, non-completed row already in widget.tasks — so it must
      // never fan out projections of its own, or every historical occurrence
      // of a series re-projects the same future dates in parallel.
      if (task.isRecurring && !task.isCompleted) {
        for (final proj in _projectRecurrenceInMonth(task, year, month)) {
          final key = '${seriesKey}_${proj.year}-${proj.month}-${proj.day}';
          if (seen.add(key)) {
            entries.add(
              _CalendarEntry(
                source: task,
                projectedDate: proj,
                isProjected: true,
              ),
            );
          }
        }
      }
    }

    return entries;
  }

  List<_CalendarEntry> _entriesForDay(DateTime day) {
    return _entriesForMonth(day.year, day.month).where((e) {
      final d = e.projectedDate;
      return d.year == day.year && d.month == day.month && d.day == day.day;
    }).toList()..sort(
      (a, b) => a.source.priority.index.compareTo(b.source.priority.index),
    );
  }

  List<_CalendarEntry> get _selectedEntries =>
      _selectedDay == null ? [] : _entriesForDay(_selectedDay!);

  Map<int, List<_CalendarEntry>> _buildMonthMap() {
    final map = <int, List<_CalendarEntry>>{};
    for (final entry in _entriesForMonth(
      _focusedMonth.year,
      _focusedMonth.month,
    )) {
      final day = entry.projectedDate.day;
      map.putIfAbsent(day, () => []).add(entry);
    }
    return map;
  }

  // ── Build ─────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final colors = LifeFlowScreenTheme.tasks(context);

    return Scaffold(
      backgroundColor: colors.body,
      appBar: AppBar(
        backgroundColor: colors.header,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        toolbarHeight: kModuleToolbarHeight,
        titleSpacing: 0,
        title: ModuleTitle(
          icon: Icons.calendar_month_rounded,
          color: LifeFlowPalette.brandEndOf(context),
          title: 'Calendar',
          subtitle: 'Your tasks day by day',
        ),
      ),
      body: Column(
        children: [
          // Fixed flex (rather than a fixed pixel height) so a 6-week month
          // fits the same allotted space as a 5-week one instead of pushing
          // the layout past the screen height.
          Expanded(
            flex: 6,
            child: Container(
              margin: const EdgeInsets.fromLTRB(12, 8, 12, 8),
              padding: const EdgeInsets.only(bottom: 6),
              decoration: lifeCardDecoration(context, colors.card),
              child: Column(
                children: [
                  _buildMonthHeader(),
                  _buildWeekDayLabels(),
                  Expanded(child: _buildCalendarGrid()),
                ],
              ),
            ),
          ),
          Expanded(flex: 5, child: _buildDayTaskList()),
        ],
      ),
    );
  }

  // ── Month / Year navigation header ───────────────────────────────────────

  Widget _buildMonthHeader() {
    final now = DateTime.now();
    final isCurrentMonth =
        _focusedMonth.year == now.year && _focusedMonth.month == now.month;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
      child: Row(
        children: [
          // ← prev year
          IconButton(
            visualDensity: VisualDensity.compact,
            icon: const Icon(Icons.keyboard_double_arrow_left, size: 20),
            tooltip: 'Previous year',
            onPressed: () => setState(() {
              _focusedMonth = DateTime(
                _focusedMonth.year - 1,
                _focusedMonth.month,
                1,
              );
              _selectedDay = null;
            }),
          ),
          // ← prev month
          IconButton(
            visualDensity: VisualDensity.compact,
            icon: const Icon(Icons.chevron_left),
            tooltip: 'Previous month',
            onPressed: () => setState(() {
              _focusedMonth = DateTime(
                _focusedMonth.year,
                _focusedMonth.month - 1,
                1,
              );
              _selectedDay = null;
            }),
          ),
          // Tappable month/year label → year picker
          Expanded(
            child: GestureDetector(
              onTap: _pickYearMonth,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  // Shrinks to fit instead of cutting the month name off.
                  Flexible(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        DateFormat('MMMM yyyy').format(_focusedMonth),
                        maxLines: 1,
                        style: Theme.of(context).textTheme.titleMedium
                            ?.copyWith(fontWeight: FontWeight.w800),
                      ),
                    ),
                  ),
                  const SizedBox(width: 4),
                  Icon(
                    Icons.arrow_drop_down,
                    size: 18,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                ],
              ),
            ),
          ),
          // next month →
          IconButton(
            visualDensity: VisualDensity.compact,
            icon: const Icon(Icons.chevron_right),
            tooltip: 'Next month',
            onPressed: () => setState(() {
              _focusedMonth = DateTime(
                _focusedMonth.year,
                _focusedMonth.month + 1,
                1,
              );
              _selectedDay = null;
            }),
          ),
          // next year →
          IconButton(
            visualDensity: VisualDensity.compact,
            icon: const Icon(Icons.keyboard_double_arrow_right, size: 20),
            tooltip: 'Next year',
            onPressed: () => setState(() {
              _focusedMonth = DateTime(
                _focusedMonth.year + 1,
                _focusedMonth.month,
                1,
              );
              _selectedDay = null;
            }),
          ),
          // Today button
          if (!isCurrentMonth)
            TextButton(
              style: TextButton.styleFrom(
                minimumSize: Size.zero,
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              onPressed: () => setState(() {
                _focusedMonth = DateTime(now.year, now.month, 1);
                _selectedDay = DateTime(now.year, now.month, now.day);
              }),
              child: const Text('Today', style: TextStyle(fontSize: 12)),
            ),
        ],
      ),
    );
  }

  Future<void> _pickYearMonth() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _focusedMonth,
      firstDate: DateTime(now.year - 10, 1),
      lastDate: DateTime(now.year + 10, 12),
      initialDatePickerMode: DatePickerMode.year,
      helpText: 'Select year & month',
    );
    if (picked != null && mounted) {
      setState(() {
        _focusedMonth = DateTime(picked.year, picked.month, 1);
        _selectedDay = null;
      });
    }
  }

  // ── Week day labels ───────────────────────────────────────────────────────

  Widget _buildWeekDayLabels() {
    const days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: Row(
        children: days
            .map(
              (d) => Expanded(
                child: Text(
                  d,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: d == 'Sat' || d == 'Sun'
                        ? LifeFlowPalette.brandEndOf(context)
                        : Theme.of(context).textTheme.bodySmall?.color,
                  ),
                ),
              ),
            )
            .toList(),
      ),
    );
  }

  // ── Calendar grid ─────────────────────────────────────────────────────────

  Widget _buildCalendarGrid() {
    final monthMap = _buildMonthMap();
    final firstDay = _focusedMonth; // already day=1
    // weekday: Mon=1 … Sun=7, we want Mon first → offset = weekday - 1
    final startOffset = (firstDay.weekday - 1) % 7;
    final daysInMonth = DateTime(
      _focusedMonth.year,
      _focusedMonth.month + 1,
      0,
    ).day;
    final totalCells = startOffset + daysInMonth;
    final rows = (totalCells / 7).ceil();

    final today = DateTime.now();

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      child: Column(
        children: List.generate(rows, (row) {
          return Expanded(
            child: Row(
              children: List.generate(7, (col) {
                final cellIndex = row * 7 + col;
                final dayNum = cellIndex - startOffset + 1;

                if (dayNum < 1 || dayNum > daysInMonth) {
                  return const Expanded(child: SizedBox());
                }

                final date = DateTime(
                  _focusedMonth.year,
                  _focusedMonth.month,
                  dayNum,
                );
                final isToday =
                    date.year == today.year &&
                    date.month == today.month &&
                    date.day == today.day;
                final isSelected =
                    _selectedDay != null &&
                    _selectedDay!.year == date.year &&
                    _selectedDay!.month == date.month &&
                    _selectedDay!.day == date.day;
                final dayTasks = monthMap[dayNum] ?? [];
                final hasOverdue = dayTasks.any(
                  (e) =>
                      !e.isCompleted &&
                      date.isBefore(
                        DateTime(today.year, today.month, today.day),
                      ),
                );
                final brand = LifeFlowPalette.brandEndOf(context);
                final late = taskToneColor(context, TaskTone.late);
                // Up to three dots, each in its task type's colour (red when
                // the day has something overdue).
                final dotColors = <Color>{
                  if (hasOverdue) late,
                  ...dayTasks
                      .where((e) => !e.isCompleted)
                      .map((e) => taskTypeColor(e.source.taskType)),
                  if (dayTasks.isNotEmpty &&
                      dayTasks.every((e) => e.isCompleted))
                    taskToneColor(context, TaskTone.done),
                }.take(3).toList();

                return Expanded(
                  child: GestureDetector(
                    onTap: () {
                      HapticFeedback.selectionClick();
                      setState(() => _selectedDay = date);
                    },
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      margin: const EdgeInsets.all(2),
                      decoration: BoxDecoration(
                        gradient: isSelected
                            ? LinearGradient(
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                                colors: [
                                  Color.lerp(brand, Colors.white, 0.15)!,
                                  brand,
                                ],
                              )
                            : null,
                        color: !isSelected && isToday
                            ? brand.withValues(alpha: 0.10)
                            : null,
                        borderRadius: BorderRadius.circular(12),
                        border: isToday && !isSelected
                            ? Border.all(
                                color: brand.withValues(alpha: 0.6),
                                width: 1.5,
                              )
                            : null,
                        boxShadow: isSelected
                            ? [
                                BoxShadow(
                                  color: brand.withValues(alpha: 0.3),
                                  blurRadius: 8,
                                  offset: const Offset(0, 3),
                                ),
                              ]
                            : null,
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            '$dayNum',
                            style: Theme.of(context).textTheme.bodySmall
                                ?.copyWith(
                                  fontWeight: isToday || isSelected
                                      ? FontWeight.w800
                                      : FontWeight.w600,
                                  color: isSelected
                                      ? Colors.white
                                      : isToday
                                      ? brand
                                      : null,
                                ),
                          ),
                          if (dotColors.isNotEmpty) ...[
                            const SizedBox(height: 2),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                for (final c in dotColors)
                                  _dot(isSelected ? Colors.white : c),
                              ],
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                );
              }),
            ),
          );
        }),
      ),
    );
  }

  Widget _dot(Color color) {
    return Container(
      width: 5,
      height: 5,
      margin: const EdgeInsets.symmetric(horizontal: 1),
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
    );
  }

  // ── Day task list ─────────────────────────────────────────────────────────

  Widget _buildDayTaskList() {
    final colors = LifeFlowScreenTheme.tasks(context);
    if (_selectedDay == null) {
      return TasksEmptyState(
        icon: Icons.touch_app_outlined,
        tone: LifeFlowPalette.brandEndOf(context),
        title: 'Pick a day',
        message: 'Tap a day in the calendar to see its tasks.',
      );
    }

    final entries = _selectedEntries;
    final now = DateTime.now();
    final isToday = DateUtils.isSameDay(_selectedDay, now);
    final heading = isToday
        ? 'Today · ${DateFormat('EEEE, d MMMM').format(_selectedDay!)}'
        : DateFormat('EEEE, d MMMM y').format(_selectedDay!);

    if (entries.isEmpty) {
      return SingleChildScrollView(
        child: TasksEmptyState(
          icon: Icons.event_available_rounded,
          tone: taskToneColor(context, TaskTone.done),
          title: 'Nothing planned',
          message: heading,
        ),
      );
    }

    return ListView(
      padding: EdgeInsets.fromLTRB(
        12,
        0,
        12,
        16 + MediaQuery.paddingOf(context).bottom,
      ),
      children: [
        EntranceMotion(
          key: ValueKey(_selectedDay),
          style: EntranceStyle.soft,
          child: TaskGroupCard(
            title: heading,
            tasks: [for (final e in entries) _entryTask(e)],
            colors: colors,
            rowBuilder: (t) {
              final entry = entries.firstWhere((e) => _entryTask(e) == t);
              return _buildCalendarTaskTile(entry, t, now);
            },
          ),
        ),
      ],
    );
  }

  /// One row's task: the real task, or a stand-in on its projected day for
  /// a future repeat (not stored yet). Cached so rows match their entries.
  final _entryTasks = Expando<TaskItem>();

  TaskItem _entryTask(_CalendarEntry e) {
    if (!e.isProjected) return e.source;
    return _entryTasks[e] ??= TaskItem()
      ..id = e.source.id
      ..uid = e.source.uid
      ..isCompleted = false
      ..updatedAt = e.source.updatedAt
      ..title = e.source.title
      ..taskType = e.source.taskType
      ..priority = e.source.priority
      ..isRecurring = true
      ..isReminderOnly = e.source.isReminderOnly
      ..dueDate = e.projectedDate
      ..createdAt = e.source.createdAt;
  }

  Future<void> _editTask(TaskItem task) async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => AddEditTaskScreen(task: task)),
    );
    // The calendar watches tasksProvider directly, so refreshing the provider
    // here is enough to update this screen too — no need to pop back up.
    if (result == true && mounted) {
      await ref.read(tasksProvider.notifier).loadData();
      ref.read(dashboardProvider.notifier).loadDashboard();
    }
  }

  Widget _buildCalendarTaskTile(
    _CalendarEntry entry,
    TaskItem shown,
    DateTime now,
  ) {
    final task = entry.source;
    final colors = LifeFlowScreenTheme.tasks(context);
    final row = TaskRow(
      task: shown,
      now: now,
      background: colors.card,
      onTap: () => _editTask(task),
      onLongPress: () {
        HapticFeedback.mediumImpact();
        _editTask(task);
      },
      // Future repeats are not stored yet, so they cannot be ticked.
      onToggle: entry.isProjected
          ? null
          : () {
              ref.read(tasksProvider.notifier).toggleComplete(task.id);
              ref.read(dashboardProvider.notifier).loadDashboard();
            },
    );
    return SwipeableListItem(
      itemName: task.title,
      onDelete: () {
        HapticFeedback.mediumImpact();
        showTaskDeleteOptions(context, ref, task);
      },
      child: row,
    );
  }
}
