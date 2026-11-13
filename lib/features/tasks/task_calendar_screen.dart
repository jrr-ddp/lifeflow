import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../app/theme/lifeflow_theme.dart';
import '../../data/models/task_item.dart';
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
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: colors.body,
      appBar: AppBar(
        backgroundColor: colors.header,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        title: const Text('Calendar View'),
      ),
      body: Column(
        children: [
          // Fixed flex (rather than a fixed pixel height) so a 6-week month
          // fits the same allotted space as a 5-week one instead of pushing
          // the layout past the screen height.
          Expanded(
            flex: 6,
            child: Container(
              margin: const EdgeInsets.fromLTRB(12, 12, 12, 8),
              padding: const EdgeInsets.only(bottom: 6),
              decoration: BoxDecoration(
                color: colors.card,
                borderRadius: BorderRadius.circular(LifeFlowTheme.radius),
                border: Border.all(color: theme.dividerColor),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: isDark ? 0.10 : 0.03),
                    blurRadius: 14,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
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
                  Flexible(
                    child: Text(
                      DateFormat('MMMM yyyy').format(_focusedMonth),
                      textAlign: TextAlign.center,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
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
                    fontWeight: FontWeight.w600,
                    color: d == 'Sat' || d == 'Sun'
                        ? Theme.of(context).colorScheme.error
                        : Theme.of(context).colorScheme.onSurface,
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
                    date.isBefore(DateTime(today.year, today.month, today.day)),
              );
              final hasUrgent = dayTasks.any(
                (e) =>
                    e.source.priority == TaskPriority.urgent && !e.isCompleted,
              );

              return Expanded(
                child: GestureDetector(
                  onTap: () => setState(() => _selectedDay = date),
                  child: Container(
                    margin: const EdgeInsets.all(2),
                    decoration: BoxDecoration(
                      color: isSelected
                          ? Theme.of(context).colorScheme.primary
                          : isToday
                          ? Theme.of(context).colorScheme.primaryContainer
                                .withValues(alpha: 0.5)
                          : null,
                      borderRadius: BorderRadius.circular(10),
                      border: isToday && !isSelected
                          ? Border.all(
                              color: Theme.of(context).colorScheme.primary,
                              width: 1.5,
                            )
                          : null,
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          '$dayNum',
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(
                                fontWeight: FontWeight.w600,
                                color: isSelected
                                    ? Theme.of(context).colorScheme.onPrimary
                                    : null,
                              ),
                        ),
                        if (dayTasks.isNotEmpty) ...[
                          const SizedBox(height: 2),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              _dot(
                                isSelected
                                    ? Colors.white
                                    : hasOverdue
                                    ? Theme.of(context).colorScheme.error
                                    : hasUrgent
                                    ? Colors.red
                                    : Theme.of(context).colorScheme.primary,
                              ),
                              if (dayTasks.length > 1)
                                _dot(
                                  isSelected
                                      ? Colors.white70
                                      : Theme.of(context).colorScheme.primary
                                            .withValues(alpha: 0.5),
                                ),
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
    if (_selectedDay == null) {
      return Center(
        child: Text(
          'Tap a day to see tasks',
          style: Theme.of(context).textTheme.bodyMedium,
        ),
      );
    }

    final entries = _selectedEntries;
    final heading = DateFormat('EEEE, d MMMM yyyy').format(_selectedDay!);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 6),
          child: Row(
            children: [
              Text(
                heading,
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: Theme.of(context).colorScheme.onSurface,
                ),
              ),
              const Spacer(),
              if (entries.isNotEmpty)
                Text(
                  '${entries.length} task${entries.length > 1 ? 's' : ''}',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
            ],
          ),
        ),
        if (entries.isEmpty)
          Expanded(
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.event_available,
                    size: 40,
                    color: Theme.of(context).textTheme.bodySmall?.color,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'No tasks this day',
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                ],
              ),
            ),
          )
        else
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              itemCount: entries.length,
              itemBuilder: (_, i) => _buildCalendarTaskTile(entries[i]),
            ),
          ),
      ],
    );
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

  Widget _buildCalendarTaskTile(_CalendarEntry entry) {
    final task = entry.source;
    final today = DateTime(
      DateTime.now().year,
      DateTime.now().month,
      DateTime.now().day,
    );
    final isOverdue =
        entry.projectedDate.isBefore(today) &&
        !entry.isCompleted &&
        !task.isReminderOnly;
    final accentColor = isOverdue
        ? Theme.of(context).colorScheme.error
        : task.priority == TaskPriority.urgent
        ? Colors.red
        : entry.isProjected
        ? Theme.of(context).colorScheme.secondary
        : Theme.of(context).colorScheme.primary;

    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: task.isReminderOnly
            ? Icon(Icons.notifications_active, color: accentColor, size: 22)
            : Icon(
                entry.isCompleted
                    ? Icons.check_circle
                    : entry.isProjected
                    ? Icons.repeat
                    : Icons.radio_button_unchecked,
                color: entry.isCompleted ? Colors.green : accentColor,
                size: 22,
              ),
        title: Text(
          task.title,
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
            decoration: entry.isCompleted ? TextDecoration.lineThrough : null,
            fontWeight: FontWeight.w600,
          ),
        ),
        subtitle: Wrap(
          spacing: 6,
          children: [
            _smallChip(
              _typeIcon(task.taskType),
              _typeName(task.taskType),
              accentColor,
            ),
            _smallChip(
              _priorityIcon(task.priority),
              _priorityName(task.priority),
              _priorityColor(task.priority),
            ),
            if (task.isRecurring)
              _smallChip(
                Icons.repeat,
                'Recurring',
                Theme.of(context).colorScheme.tertiary,
              ),
            if (entry.isProjected)
              _smallChip(
                Icons.schedule,
                'Upcoming',
                Theme.of(context).colorScheme.secondary,
              ),
          ],
        ),
        trailing: PopupMenuButton<String>(
          icon: const Icon(Icons.more_vert, size: 18),
          onSelected: (value) {
            if (value == 'edit') {
              _editTask(task);
            } else if (value == 'delete') {
              showTaskDeleteOptions(context, ref, task);
            }
          },
          itemBuilder: (_) => const [
            PopupMenuItem(value: 'edit', child: Text('Edit')),
            PopupMenuItem(value: 'delete', child: Text('Delete')),
          ],
        ),
        onTap: () => _editTask(task),
      ),
    );
  }

  Widget _smallChip(IconData icon, String label, Color color) {
    return Container(
      margin: const EdgeInsets.only(top: 4),
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 10, color: color),
          const SizedBox(width: 3),
          Text(
            label,
            style: TextStyle(
              color: color,
              fontSize: 10,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  // ── Static helpers ────────────────────────────────────────────────────────

  static IconData _typeIcon(TaskType t) {
    switch (t) {
      case TaskType.personal:
        return Icons.person_outline;
      case TaskType.work:
        return Icons.work_outline;
      case TaskType.shopping:
        return Icons.shopping_cart_outlined;
      case TaskType.health:
        return Icons.favorite_outline;
      case TaskType.birthday:
        return Icons.cake_outlined;
      case TaskType.appointment:
        return Icons.event_outlined;
      case TaskType.financial:
        return Icons.account_balance_wallet_outlined;
      case TaskType.custom:
        return Icons.label_outline;
    }
  }

  static String _typeName(TaskType t) {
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

  static IconData _priorityIcon(TaskPriority p) {
    switch (p) {
      case TaskPriority.low:
        return Icons.keyboard_double_arrow_down;
      case TaskPriority.medium:
        return Icons.drag_handle;
      case TaskPriority.high:
        return Icons.keyboard_double_arrow_up;
      case TaskPriority.urgent:
        return Icons.warning_amber;
    }
  }

  static String _priorityName(TaskPriority p) {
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

  static Color _priorityColor(TaskPriority p) {
    switch (p) {
      case TaskPriority.low:
        return Colors.blueGrey;
      case TaskPriority.medium:
        return Colors.orange;
      case TaskPriority.high:
        return Colors.deepOrange;
      case TaskPriority.urgent:
        return Colors.red;
    }
  }
}
