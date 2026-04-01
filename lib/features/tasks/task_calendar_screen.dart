import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../data/models/task_item.dart';
import 'add_edit_task_screen.dart';

class TaskCalendarScreen extends StatefulWidget {
  final List<TaskItem> tasks;

  const TaskCalendarScreen({super.key, required this.tasks});

  @override
  State<TaskCalendarScreen> createState() => _TaskCalendarScreenState();
}

class _TaskCalendarScreenState extends State<TaskCalendarScreen> {
  late DateTime _focusedMonth;
  DateTime? _selectedDay;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _focusedMonth = DateTime(now.year, now.month, 1);
    _selectedDay = DateTime(now.year, now.month, now.day);
  }

  // ── Helpers ───────────────────────────────────────────────────────────────

  List<TaskItem> _tasksForDay(DateTime day) {
    return widget.tasks.where((t) {
      if (t.dueDate == null) return false;
      final d = t.dueDate!;
      return d.year == day.year && d.month == day.month && d.day == day.day;
    }).toList()
      ..sort((a, b) => a.priority.index.compareTo(b.priority.index));
  }

  List<TaskItem> get _selectedTasks =>
      _selectedDay == null ? [] : _tasksForDay(_selectedDay!);

  Map<int, List<TaskItem>> _buildMonthMap() {
    final map = <int, List<TaskItem>>{};
    final year = _focusedMonth.year;
    final month = _focusedMonth.month;
    for (final t in widget.tasks) {
      if (t.dueDate == null) continue;
      final d = t.dueDate!;
      if (d.year == year && d.month == month) {
        map.putIfAbsent(d.day, () => []).add(t);
      }
    }
    return map;
  }

  // ── Build ─────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Calendar View'),
      ),
      body: Column(
        children: [
          _buildMonthHeader(),
          _buildWeekDayLabels(),
          _buildCalendarGrid(),
          const Divider(height: 1),
          Expanded(child: _buildDayTaskList()),
        ],
      ),
    );
  }

  // ── Month / Year navigation header ───────────────────────────────────────

  Widget _buildMonthHeader() {
    final now = DateTime.now();
    final isCurrentMonth = _focusedMonth.year == now.year &&
        _focusedMonth.month == now.month;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
      child: Row(
        children: [
          // ← prev year
          IconButton(
            icon: const Icon(Icons.keyboard_double_arrow_left, size: 20),
            tooltip: 'Previous year',
            onPressed: () => setState(() {
              _focusedMonth =
                  DateTime(_focusedMonth.year - 1, _focusedMonth.month, 1);
              _selectedDay = null;
            }),
          ),
          // ← prev month
          IconButton(
            icon: const Icon(Icons.chevron_left),
            tooltip: 'Previous month',
            onPressed: () => setState(() {
              _focusedMonth =
                  DateTime(_focusedMonth.year, _focusedMonth.month - 1, 1);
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
                  Text(
                    DateFormat('MMMM yyyy').format(_focusedMonth),
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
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
              _focusedMonth =
                  DateTime(_focusedMonth.year, _focusedMonth.month + 1, 1);
              _selectedDay = null;
            }),
          ),
          // next year →
          IconButton(
            icon: const Icon(Icons.keyboard_double_arrow_right, size: 20),
            tooltip: 'Next year',
            onPressed: () => setState(() {
              _focusedMonth =
                  DateTime(_focusedMonth.year + 1, _focusedMonth.month, 1);
              _selectedDay = null;
            }),
          ),
          // Today button
          if (!isCurrentMonth)
            TextButton(
              style: TextButton.styleFrom(
                minimumSize: Size.zero,
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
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
                            : null,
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
    final daysInMonth =
        DateTime(_focusedMonth.year, _focusedMonth.month + 1, 0).day;
    final totalCells = startOffset + daysInMonth;
    final rows = (totalCells / 7).ceil();

    final today = DateTime.now();

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      child: Column(
        children: List.generate(rows, (row) {
          return Row(
            children: List.generate(7, (col) {
              final cellIndex = row * 7 + col;
              final dayNum = cellIndex - startOffset + 1;

              if (dayNum < 1 || dayNum > daysInMonth) {
                return const Expanded(child: SizedBox(height: 48));
              }

              final date = DateTime(_focusedMonth.year, _focusedMonth.month, dayNum);
              final isToday = date.year == today.year &&
                  date.month == today.month &&
                  date.day == today.day;
              final isSelected = _selectedDay != null &&
                  _selectedDay!.year == date.year &&
                  _selectedDay!.month == date.month &&
                  _selectedDay!.day == date.day;
              final dayTasks = monthMap[dayNum] ?? [];
              final hasOverdue = dayTasks.any(
                (t) => !t.isCompleted && date.isBefore(
                  DateTime(today.year, today.month, today.day),
                ),
              );
              final hasUrgent = dayTasks.any(
                (t) => t.priority == TaskPriority.urgent && !t.isCompleted,
              );

              return Expanded(
                child: GestureDetector(
                  onTap: () => setState(() => _selectedDay = date),
                  child: Container(
                    height: 52,
                    margin: const EdgeInsets.all(2),
                    decoration: BoxDecoration(
                      color: isSelected
                          ? Theme.of(context).colorScheme.primary
                          : isToday
                              ? Theme.of(context)
                                  .colorScheme
                                  .primaryContainer
                                  .withValues(alpha: 0.5)
                              : null,
                      borderRadius: BorderRadius.circular(8),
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
                          style:
                              Theme.of(context).textTheme.bodySmall?.copyWith(
                                    fontWeight: FontWeight.w600,
                                    color: isSelected
                                        ? Theme.of(context)
                                            .colorScheme
                                            .onPrimary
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
                                            : Theme.of(context)
                                                .colorScheme
                                                .primary,
                              ),
                              if (dayTasks.length > 1)
                                _dot(
                                  isSelected
                                      ? Colors.white70
                                      : Theme.of(context)
                                          .colorScheme
                                          .primary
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

    final tasks = _selectedTasks;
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
                style: Theme.of(context)
                    .textTheme
                    .titleSmall
                    ?.copyWith(fontWeight: FontWeight.w700),
              ),
              const Spacer(),
              if (tasks.isNotEmpty)
                Text(
                  '${tasks.length} task${tasks.length > 1 ? 's' : ''}',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
            ],
          ),
        ),
        if (tasks.isEmpty)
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
              itemCount: tasks.length,
              itemBuilder: (_, i) => _buildCalendarTaskTile(tasks[i]),
            ),
          ),
      ],
    );
  }

  Widget _buildCalendarTaskTile(TaskItem task) {
    final today =
        DateTime(DateTime.now().year, DateTime.now().month, DateTime.now().day);
    final isOverdue = task.dueDate != null &&
        task.dueDate!.isBefore(today) &&
        !task.isCompleted &&
        !task.isReminderOnly;
    final accentColor = isOverdue
        ? Theme.of(context).colorScheme.error
        : task.priority == TaskPriority.urgent
            ? Colors.red
            : Theme.of(context).colorScheme.primary;

    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: task.isReminderOnly
            ? Icon(Icons.notifications_active, color: accentColor, size: 22)
            : Icon(
                task.isCompleted
                    ? Icons.check_circle
                    : Icons.radio_button_unchecked,
                color: task.isCompleted
                    ? Colors.green
                    : accentColor,
                size: 22,
              ),
        title: Text(
          task.title,
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                decoration:
                    task.isCompleted ? TextDecoration.lineThrough : null,
                fontWeight: FontWeight.w600,
              ),
        ),
        subtitle: Wrap(
          spacing: 6,
          children: [
            _smallChip(_typeIcon(task.taskType), _typeName(task.taskType),
                accentColor),
            _smallChip(_priorityIcon(task.priority), _priorityName(task.priority),
                _priorityColor(task.priority)),
            if (task.isRecurring)
              _smallChip(Icons.repeat, 'Recurring',
                  Theme.of(context).colorScheme.tertiary),
          ],
        ),
        trailing: const Icon(Icons.chevron_right, size: 18),
        onTap: () async {
          final result = await Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => AddEditTaskScreen(task: task),
            ),
          );
          if (result == true && mounted) {
            Navigator.pop(context, true);
          }
        },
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
          Text(label,
              style: TextStyle(
                  color: color, fontSize: 10, fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }

  // ── Static helpers ────────────────────────────────────────────────────────

  static IconData _typeIcon(TaskType t) {
    switch (t) {
      case TaskType.personal:    return Icons.person_outline;
      case TaskType.work:        return Icons.work_outline;
      case TaskType.shopping:    return Icons.shopping_cart_outlined;
      case TaskType.health:      return Icons.favorite_outline;
      case TaskType.birthday:    return Icons.cake_outlined;
      case TaskType.appointment: return Icons.event_outlined;
      case TaskType.financial:   return Icons.account_balance_wallet_outlined;
      case TaskType.custom:      return Icons.label_outline;
    }
  }

  static String _typeName(TaskType t) {
    switch (t) {
      case TaskType.personal:    return 'Personal';
      case TaskType.work:        return 'Work';
      case TaskType.shopping:    return 'Shopping';
      case TaskType.health:      return 'Health';
      case TaskType.birthday:    return 'Birthday';
      case TaskType.appointment: return 'Appointment';
      case TaskType.financial:   return 'Financial';
      case TaskType.custom:      return 'Custom';
    }
  }

  static IconData _priorityIcon(TaskPriority p) {
    switch (p) {
      case TaskPriority.low:    return Icons.keyboard_double_arrow_down;
      case TaskPriority.medium: return Icons.drag_handle;
      case TaskPriority.high:   return Icons.keyboard_double_arrow_up;
      case TaskPriority.urgent: return Icons.warning_amber;
    }
  }

  static String _priorityName(TaskPriority p) {
    switch (p) {
      case TaskPriority.low:    return 'Low';
      case TaskPriority.medium: return 'Medium';
      case TaskPriority.high:   return 'High';
      case TaskPriority.urgent: return 'Urgent';
    }
  }

  static Color _priorityColor(TaskPriority p) {
    switch (p) {
      case TaskPriority.low:    return Colors.blueGrey;
      case TaskPriority.medium: return Colors.orange;
      case TaskPriority.high:   return Colors.deepOrange;
      case TaskPriority.urgent: return Colors.red;
    }
  }
}
