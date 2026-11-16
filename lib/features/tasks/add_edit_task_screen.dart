import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:uuid/uuid.dart';
import '../../data/models/task_item.dart';
import '../../data/repositories/task_repository.dart';
import '../../core/text_suggestions/suggestion_providers.dart';
import '../../core/utils/error_handler.dart';
import '../../core/utils/validators.dart';
import '../../core/widgets/form_section.dart';
import '../../core/widgets/smart_text_field.dart';
import '../../app/theme/lifeflow_theme.dart';
import '../../core/widgets/motion.dart';
import 'nlp_task_parser.dart';
import 'reminder_time_suggestions.dart';
import 'widgets/task_parts.dart';

// Helper wrapper for mutable sub-task entries in the form
class _SubTaskEntry {
  final String uid;
  String title;
  bool isCompleted;
  _SubTaskEntry({
    required this.uid,
    required this.title,
    this.isCompleted = false,
  });
}

class AddEditTaskScreen extends ConsumerStatefulWidget {
  final TaskItem? task;

  /// When true and [task] is an edit, saves changes to this occurrence AND
  /// all non-completed future occurrences in the same series.
  final bool updateFuture;

  const AddEditTaskScreen({super.key, this.task, this.updateFuture = false});

  @override
  ConsumerState<AddEditTaskScreen> createState() => _AddEditTaskScreenState();
}

class _AddEditTaskScreenState extends ConsumerState<AddEditTaskScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _subTaskController = TextEditingController();
  final _uuid = const Uuid();

  TaskPriority _priority = TaskPriority.medium;
  TaskType _taskType = TaskType.personal;
  bool _isReminderOnly = false;
  DateTime? _dueDate;
  List<DateTime> _reminderTimes = [];
  NotificationIntensity _intensity = NotificationIntensity.medium;
  bool _isRecurring = false;
  RecurrenceType _recurrenceType = RecurrenceType.weekly;
  int _recurrenceInterval = 1;
  DateTime? _recurrenceEndDate;
  int? _recurrenceMaxOccurrences;
  List<int> _recurrenceDays = [];
  List<_SubTaskEntry> _subTasks = [];
  bool _loading = false;
  NlpParseResult? _nlpResult;

  @override
  void initState() {
    super.initState();

    if (widget.task != null) {
      final t = widget.task!;
      _titleController.text = t.title;
      _descriptionController.text = t.description ?? '';
      _priority = t.priority;
      _dueDate = t.dueDate;
      _taskType = t.taskType;
      _isReminderOnly = t.isReminderOnly;
      _reminderTimes = List.from(t.reminderTimes);
      _intensity = t.notificationIntensity;
      _isRecurring = t.isRecurring;
      _recurrenceType = t.recurrenceType;
      _recurrenceInterval = t.recurrenceInterval;
      _recurrenceEndDate = t.recurrenceEndDate;
      _recurrenceMaxOccurrences = t.recurrenceMaxOccurrences;
      _recurrenceDays = List.from(t.recurrenceDays);
      _subTasks = t.subTasks
          .map(
            (s) => _SubTaskEntry(
              uid: s.uid.isNotEmpty ? s.uid : _uuid.v4(),
              title: s.title,
              isCompleted: s.isCompleted,
            ),
          )
          .toList();
    }

    _titleController.addListener(_onTitleChanged);
  }

  @override
  void dispose() {
    _titleController.removeListener(_onTitleChanged);
    _titleController.dispose();
    _descriptionController.dispose();
    _subTaskController.dispose();
    super.dispose();
  }

  void _onTitleChanged() {
    final result = NlpTaskParser.parse(_titleController.text);
    setState(() => _nlpResult = result.hasAnySuggestion ? result : null);
  }

  void _applyNlpSuggestions() {
    if (_nlpResult == null) return;
    setState(() {
      if (_nlpResult!.suggestedDate != null) {
        _dueDate = _nlpResult!.suggestedDate;
        if (_reminderTimes.isEmpty &&
            _nlpResult!.suggestedReminderOffsets.isNotEmpty) {
          _applyReminderOffsets(_nlpResult!.suggestedReminderOffsets);
        }
      }
      if (_nlpResult!.suggestedType != null) {
        _taskType = _nlpResult!.suggestedType!;
      }
      if (_nlpResult!.suggestedPriority != null) {
        _priority = _nlpResult!.suggestedPriority!;
      }
      if (_nlpResult!.suggestedReminderOnly == true) {
        _isReminderOnly = true;
      }
      _nlpResult = null;
    });
  }

  /// Shifts stored reminder times from [oldDue] → [newDue] keeping the same
  /// relative offset and time-of-day. Drops any that become past after shifting.
  List<DateTime> _shiftReminderTimes(
    List<DateTime> original,
    DateTime oldDue,
    DateTime newDue,
  ) {
    final now = DateTime.now();
    final shifted = original
        .map((r) {
          final offset = oldDue.difference(r); // how far before due date
          final raw = newDue.subtract(offset);
          return DateTime(raw.year, raw.month, raw.day, r.hour, r.minute);
        })
        .where((dt) => dt.isAfter(now))
        .toList();
    shifted.sort();
    return shifted;
  }

  void _applyReminderOffsets(List<Duration> offsets) {
    if (_dueDate == null) return;
    // Anchor = actual task time if the user set one, otherwise 9 AM default.
    final hasTime = _dueDate!.hour != 0 || _dueDate!.minute != 0;
    final anchor = hasTime
        ? _dueDate!
        : DateTime(_dueDate!.year, _dueDate!.month, _dueDate!.day, 9, 0);
    for (final offset in offsets) {
      final dt = anchor.subtract(offset);
      if (!_reminderTimes.any((r) => r == dt) && dt.isAfter(DateTime.now())) {
        _reminderTimes.add(dt);
      }
    }
    _reminderTimes.sort();
  }

  void _applySmartDefaults() {
    if (_dueDate == null || _reminderTimes.isNotEmpty) return;
    List<Duration> offsets;
    switch (_taskType) {
      case TaskType.birthday:
        offsets = [const Duration(days: 7), const Duration(days: 1)];
        break;
      case TaskType.appointment:
        offsets = [const Duration(days: 1), const Duration(hours: 2)];
        break;
      case TaskType.financial:
      case TaskType.work:
        offsets = [const Duration(days: 1)];
        break;
      default:
        offsets = [];
    }
    if (_priority == TaskPriority.urgent) {
      offsets = [
        const Duration(days: 3),
        const Duration(days: 1),
        const Duration(hours: 2),
      ];
    }
    _applyReminderOffsets(offsets);
  }

  Future<void> _saveTask() async {
    if (!_formKey.currentState!.validate()) return;

    // Weekly recurring with no days selected AND no due date → can't determine
    // which weekday to repeat on.
    if (_isRecurring &&
        _recurrenceType == RecurrenceType.weekly &&
        _recurrenceDays.isEmpty &&
        _dueDate == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Select at least one repeat day, or set a due date.'),
        ),
      );
      return;
    }

    // Warn (non-blocking) if all reminder times are already in the past — the
    // OS will never fire them. Only when the user changed the reminders in
    // this edit: an old task's long-gone reminders shouldn't nag every time
    // a subtask is ticked.
    final original = widget.task?.reminderTimes ?? const <DateTime>[];
    final remindersChanged = !listEquals(original, _reminderTimes);
    if (remindersChanged &&
        _reminderTimes.isNotEmpty &&
        _reminderTimes.every((r) => !r.isAfter(DateTime.now()))) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Saved. The reminder time has already passed, so no alert will '
            'ring — pick a later time if you want one.',
          ),
          duration: Duration(seconds: 5),
        ),
      );
      // Don't block save — the user might intentionally want no reminder.
    }

    setState(() => _loading = true);

    try {
      final task = widget.task ?? TaskItem();
      task
        ..title = _titleController.text.trim()
        ..description = _descriptionController.text.isEmpty
            ? null
            : _descriptionController.text
        ..priority = _priority
        ..taskType = _taskType
        ..isReminderOnly = _isReminderOnly
        ..dueDate = _dueDate
        ..reminderTimes = _reminderTimes
        ..notificationIntensity = _intensity
        ..isRecurring = _isRecurring
        ..recurrenceType = _recurrenceType
        ..recurrenceInterval = _recurrenceInterval
        ..recurrenceEndDate = _recurrenceEndDate
        ..recurrenceMaxOccurrences = _recurrenceMaxOccurrences
        ..recurrenceDays = List.from(_recurrenceDays)
        ..subTasks = _subTasks
            .map(
              (s) => SubTask()
                ..uid = s.uid
                ..title = s.title
                ..isCompleted = s.isCompleted,
            )
            .toList();

      final repo = TaskRepository();
      if (widget.task == null) {
        await repo.create(task);
        if (!mounted) return;
        context.showSuccess('Task created successfully');
      } else if (widget.updateFuture) {
        await repo.updateThisAndFuture(task);
        if (!mounted) return;
        context.showSuccess('This and all future occurrences updated');
      } else {
        await repo.update(task);
        if (!mounted) return;
        context.showSuccess('Task updated successfully');
      }
      Navigator.pop(context, true);
    } catch (e) {
      ErrorHandler.logError('AddEditTask._save', e);
      if (!mounted) return;
      context.showError(e);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  // ── Build ─────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.task != null;
    final colors = LifeFlowScreenTheme.tasks(context);

    return Scaffold(
      backgroundColor: colors.body,
      appBar: AppBar(
        backgroundColor: colors.header,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        title: Text(isEdit ? 'Edit Task' : 'Add Task'),
      ),
      bottomNavigationBar: FormSaveBar(
        colors: colors,
        loading: _loading,
        onPressed: _saveTask,
        label: isEdit ? 'Update Task' : 'Save Task',
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              EntranceMotion(
                style: EntranceStyle.flip,
                child: TaskPreviewCard(
                  title: _titleController.text.trim(),
                  type: _taskType,
                  priority: _priority,
                  dueDate: _dueDate,
                  isReminderOnly: _isReminderOnly,
                  repeat: _isRecurring ? _recurringSummary() : null,
                  reminders: _reminderTimes.length,
                  subTasks: _subTasks.length,
                  colors: colors,
                ),
              ),
              const SizedBox(height: 14),
              // Title, smart suggestions, description
              FormSection(
                colors: colors,
                title: 'Task',
                icon: Icons.task_alt_rounded,
                children: [
                  _buildTitleField(),
                  if (_nlpResult != null) _buildNlpSuggestionCard(),
                  const SizedBox(height: 16),
                  _buildDescriptionField(),
                ],
              ),

              // Type + priority
              FormSection(
                colors: colors,
                title: 'Type & priority',
                icon: Icons.label_outline_rounded,
                children: [
                  const FormFieldLabel('Type'),
                  _buildTaskTypeChips(),
                  const SizedBox(height: 16),
                  const FormFieldLabel('Priority'),
                  _buildPriorityChips(),
                ],
              ),

              // Date, reminders, reminder-only
              FormSection(
                colors: colors,
                title: 'When',
                icon: Icons.event_rounded,
                children: [
                  _buildDueDatePicker(),
                  if (_dueDate != null) ...[
                    const SizedBox(height: 16),
                    _buildReminderTimesSection(),
                  ],
                  const SizedBox(height: 16),
                  _buildReminderOnlyToggle(),
                ],
              ),

              FormCard(colors: colors, child: _buildRecurringSection()),
              FormCard(colors: colors, child: _buildSubTasksSection()),
            ],
          ),
        ),
      ),
    );
  }

  // ── Title + NLP ───────────────────────────────────────────────────────────

  Widget _buildTitleField() {
    return SmartTextField(
      controller: _titleController,
      suggestionField: SuggestionField.taskTitle,
      decoration: const InputDecoration(
        labelText: 'Task Title',
        hintText: 'What needs to be done?',
        prefixIcon: Icon(Icons.task_alt),
        helperText:
            'Tip: Type "birthday tomorrow" or "urgent meeting" for smart suggestions',
        helperMaxLines: 2,
      ),
      validator: Validators.taskTitle,
      autofocus: widget.task == null,
    );
  }

  Widget _buildNlpSuggestionCard() {
    final r = _nlpResult!;
    final chips = <Widget>[];

    if (r.suggestedDate != null) {
      chips.add(
        _nlpChip(
          Icons.calendar_today,
          DateFormat('MMM d, yyyy').format(r.suggestedDate!),
          Colors.blue,
        ),
      );
    }
    if (r.suggestedType != null) {
      chips.add(
        _nlpChip(
          _typeIcon(r.suggestedType!),
          _typeName(r.suggestedType!),
          Colors.green,
        ),
      );
    }
    if (r.suggestedPriority != null) {
      chips.add(
        _nlpChip(
          Icons.flag,
          _priorityName(r.suggestedPriority!),
          _priorityColor(r.suggestedPriority!),
        ),
      );
    }
    if (r.suggestedReminderOnly == true) {
      chips.add(_nlpChip(Icons.notifications, 'Reminder Only', Colors.orange));
    }

    return Container(
      margin: const EdgeInsets.only(top: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Theme.of(
          context,
        ).colorScheme.primaryContainer.withValues(alpha: 0.3),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.3),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.auto_awesome,
                size: 16,
                color: Theme.of(context).colorScheme.primary,
              ),
              const SizedBox(width: 6),
              Text(
                'Smart Suggestions',
                style: Theme.of(context).textTheme.labelMedium?.copyWith(
                  color: Theme.of(context).colorScheme.primary,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const Spacer(),
              GestureDetector(
                onTap: () => setState(() => _nlpResult = null),
                child: Icon(
                  Icons.close,
                  size: 16,
                  color: Theme.of(context).textTheme.bodySmall?.color,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Wrap(spacing: 6, runSpacing: 6, children: chips),
          const SizedBox(height: 8),
          FilledButton.tonal(
            onPressed: _applyNlpSuggestions,
            style: FilledButton.styleFrom(
              minimumSize: const Size(0, 32),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 0),
              textStyle: const TextStyle(fontSize: 13),
            ),
            child: const Text('Apply All Suggestions'),
          ),
        ],
      ),
    );
  }

  Widget _nlpChip(IconData icon, String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: color),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              color: color,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  // ── Description ───────────────────────────────────────────────────────────

  Widget _buildDescriptionField() {
    return SmartTextField(
      controller: _descriptionController,
      suggestionField: SuggestionField.taskDescription,
      decoration: const InputDecoration(
        labelText: 'Description (Optional)',
        hintText: 'Add more details...',
      ),
      maxLines: 3,
      maxLength: 500,
      validator: (value) => Validators.note(value, maxLength: 500),
    );
  }

  // ── Task Type ─────────────────────────────────────────────────────────────

  Widget _buildTaskTypeChips() {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: TaskType.values.map((type) {
        final isSelected = _taskType == type;
        final c = taskTypeColor(type);
        return ChoiceChip(
          avatar: Icon(taskTypeIcon(type), size: 16, color: c),
          label: Text(_typeName(type)),
          selected: isSelected,
          showCheckmark: false,
          onSelected: (_) => setState(() {
            HapticFeedback.selectionClick();
            _taskType = type;
            _applySmartDefaults();
          }),
          selectedColor: c.withValues(alpha: 0.18),
          side: BorderSide(
            color: isSelected
                ? c.withValues(alpha: 0.5)
                : Theme.of(context).dividerColor,
          ),
          labelStyle: TextStyle(
            color: isSelected ? c : null,
            fontWeight: isSelected ? FontWeight.w800 : FontWeight.w500,
            fontSize: 12.5,
          ),
        );
      }).toList(),
    );
  }

  // ── Due Date ──────────────────────────────────────────────────────────────

  Widget _buildDueDatePicker() {
    // True when the user has explicitly set a time (non-midnight stored in dueDate).
    final hasTime =
        _dueDate != null && (_dueDate!.hour != 0 || _dueDate!.minute != 0);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const FormFieldLabel('Due date (optional)'),
        _buildQuickDateChips(hasTime),
        const SizedBox(height: 10),
        // ── Date row ────────────────────────────────────────────────────────
        ListTile(
          dense: true,
          leading: const Icon(Icons.calendar_today),
          title: Text(
            _dueDate == null
                ? 'No due date set'
                : DateFormat('EEE, MMM d, yyyy').format(_dueDate!),
          ),
          trailing: _dueDate != null
              ? IconButton(
                  icon: const Icon(Icons.clear, size: 18),
                  onPressed: () => setState(() {
                    _dueDate = null;
                    _reminderTimes.clear();
                  }),
                  tooltip: 'Clear date',
                )
              : null,
          onTap: () async {
            final date = await showDatePicker(
              context: context,
              initialDate: _dueDate ?? DateTime.now(),
              firstDate: DateTime.now(),
              lastDate: DateTime.now().add(const Duration(days: 3650)),
            );
            if (date != null) _setDueDay(date, hasTime);
          },
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: BorderSide(color: Theme.of(context).dividerColor),
          ),
        ),
        // ── Time row (shown only after a date is picked) ─────────────────
        if (_dueDate != null) ...[
          const SizedBox(height: 8),
          ListTile(
            dense: true,
            leading: Icon(
              Icons.access_time,
              color: hasTime ? Theme.of(context).colorScheme.primary : null,
            ),
            title: Text(
              hasTime
                  ? 'At ${DateFormat('h:mm a').format(_dueDate!)}'
                  : 'No time set  (reminders default to 9:00 AM)',
              style: hasTime
                  ? null
                  : Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
            ),
            trailing: hasTime
                ? IconButton(
                    icon: const Icon(Icons.clear, size: 18),
                    onPressed: () => setState(() {
                      // Strip the time — back to midnight, reminders reset
                      _dueDate = DateTime(
                        _dueDate!.year,
                        _dueDate!.month,
                        _dueDate!.day,
                      );
                      _reminderTimes.clear();
                      _applySmartDefaults();
                    }),
                    tooltip: 'Clear time',
                  )
                : null,
            onTap: () async {
              final initial = hasTime
                  ? TimeOfDay(hour: _dueDate!.hour, minute: _dueDate!.minute)
                  : const TimeOfDay(hour: 9, minute: 0);
              final picked = await showTimePicker(
                context: context,
                initialTime: initial,
              );
              if (picked != null) {
                setState(() {
                  _dueDate = DateTime(
                    _dueDate!.year,
                    _dueDate!.month,
                    _dueDate!.day,
                    picked.hour,
                    picked.minute,
                  );
                  // Recalculate reminders using the new anchor time
                  _reminderTimes.clear();
                  _applySmartDefaults();
                });
              }
            },
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
              side: BorderSide(color: Theme.of(context).dividerColor),
            ),
          ),
        ],
      ],
    );
  }

  /// Sets the due day, keeping any time already chosen and shifting
  /// existing reminders by the same amount.
  void _setDueDay(DateTime date, bool hasTime) {
    setState(() {
      final prevDue = _dueDate;
      _dueDate = DateTime(
        date.year,
        date.month,
        date.day,
        hasTime ? _dueDate!.hour : 0,
        hasTime ? _dueDate!.minute : 0,
      );
      if (prevDue != null && _reminderTimes.isNotEmpty) {
        // Shift existing reminders to match the new date,
        // preserving the same offset (e.g. "1 day before").
        _reminderTimes = _shiftReminderTimes(
          _reminderTimes,
          prevDue,
          _dueDate!,
        );
      } else {
        _applySmartDefaults();
      }
    });
  }

  /// One-tap days: Today, Tomorrow, This weekend, Next week.
  Widget _buildQuickDateChips(bool hasTime) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final saturday = today.add(
      Duration(days: (DateTime.saturday - today.weekday) % 7),
    );
    final nextMonday = today.add(Duration(days: 8 - today.weekday));
    final options = <(String, DateTime)>[
      ('Today', today),
      ('Tomorrow', today.add(const Duration(days: 1))),
      ('Weekend', saturday),
      ('Next week', nextMonday),
    ];
    final brand = LifeFlowPalette.brandEndOf(context);
    bool same(DateTime a, DateTime? b) =>
        b != null && a.year == b.year && a.month == b.month && a.day == b.day;

    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final (label, day) in options)
          ChoiceChip(
            label: Text(label),
            selected: same(day, _dueDate),
            showCheckmark: false,
            selectedColor: brand.withValues(alpha: 0.16),
            side: BorderSide(
              color: same(day, _dueDate)
                  ? brand.withValues(alpha: 0.5)
                  : Theme.of(context).dividerColor,
            ),
            labelStyle: TextStyle(
              fontWeight: same(day, _dueDate)
                  ? FontWeight.w800
                  : FontWeight.w500,
              color: same(day, _dueDate) ? brand : null,
            ),
            onSelected: (_) {
              HapticFeedback.selectionClick();
              _setDueDay(day, hasTime);
            },
          ),
      ],
    );
  }

  // ── Notification Intensity ────────────────────────────────────────────────

  Widget _buildIntensitySelector() {
    const options = [
      (
        value: NotificationIntensity.light,
        icon: Icons.notifications_outlined,
        label: 'Light',
        sub: 'Banner + brief sound',
        color: Colors.blueGrey,
      ),
      (
        value: NotificationIntensity.medium,
        icon: Icons.notifications_active_outlined,
        label: 'Medium',
        sub: 'Heads-up + sound',
        color: Colors.orange,
      ),
      (
        value: NotificationIntensity.strong,
        icon: Icons.notification_important_outlined,
        label: 'Strong',
        sub: 'Full-screen + alarm',
        color: Colors.red,
      ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Alert Style', style: Theme.of(context).textTheme.labelMedium),
        const SizedBox(height: 8),
        Row(
          children: options.map((opt) {
            final selected = _intensity == opt.value;
            final color = opt.color as Color;
            return Expanded(
              child: GestureDetector(
                onTap: () => setState(() => _intensity = opt.value),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 150),
                  margin: const EdgeInsets.only(right: 6),
                  padding: const EdgeInsets.symmetric(
                    vertical: 10,
                    horizontal: 6,
                  ),
                  decoration: BoxDecoration(
                    color: selected
                        ? color.withValues(alpha: 0.15)
                        : Theme.of(context).colorScheme.surfaceContainerHighest
                              .withValues(alpha: 0.5),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: selected ? color : Theme.of(context).dividerColor,
                      width: selected ? 2 : 1,
                    ),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(opt.icon, size: 20, color: selected ? color : null),
                      const SizedBox(height: 4),
                      Text(
                        opt.label,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: selected ? color : null,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        opt.sub,
                        textAlign: TextAlign.center,
                        style: Theme.of(
                          context,
                        ).textTheme.bodySmall?.copyWith(fontSize: 10),
                      ),
                    ],
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }

  // ── Reminder Times ────────────────────────────────────────────────────────

  Widget _buildReminderTimesSection() {
    final quickOptions = _dueDate != null
        ? ReminderTimeSuggestions.getQuickAddOptions(_dueDate!)
        : <ReminderQuickAdd>[];

    return _buildSection(
      'Reminder Times',
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Intensity selector ───────────────────────────────────────────
          _buildIntensitySelector(),
          const SizedBox(height: 12),
          // Quick-add preset chips + smart defaults + custom picker
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              ...quickOptions.map((opt) {
                final alreadyAdded = _reminderTimes.any((r) => r == opt.time);
                return ActionChip(
                  avatar: Icon(alreadyAdded ? Icons.check : opt.icon, size: 14),
                  label: Text(opt.label, style: const TextStyle(fontSize: 12)),
                  backgroundColor: alreadyAdded
                      ? Theme.of(context).colorScheme.primaryContainer
                      : null,
                  onPressed: alreadyAdded
                      ? null
                      : () => setState(() {
                          _reminderTimes.add(opt.time);
                          _reminderTimes.sort();
                        }),
                );
              }),
              // Smart defaults button
              if (_dueDate != null)
                ActionChip(
                  avatar: const Icon(Icons.auto_awesome, size: 14),
                  label: const Text(
                    'Smart defaults',
                    style: TextStyle(fontSize: 12),
                  ),
                  onPressed: () {
                    final suggested =
                        ReminderTimeSuggestions.getSuggestedReminders(
                          taskType: _taskType,
                          priority: _priority,
                          dueDate: _dueDate!,
                        );
                    setState(() {
                      for (final dt in suggested) {
                        if (!_reminderTimes.any((r) => r == dt)) {
                          _reminderTimes.add(dt);
                        }
                      }
                      _reminderTimes.sort();
                    });
                  },
                ),
              // Custom date+time picker
              ActionChip(
                avatar: const Icon(Icons.add_alarm, size: 14),
                label: const Text('Custom…', style: TextStyle(fontSize: 12)),
                onPressed: () => _pickCustomReminder(),
              ),
            ],
          ),
          // Scheduled reminders list
          if (_reminderTimes.isNotEmpty) ...[
            const SizedBox(height: 10),
            Text('Scheduled:', style: Theme.of(context).textTheme.labelMedium),
            const SizedBox(height: 6),
            ..._reminderTimes.map(
              (dt) => Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Row(
                  children: [
                    const Icon(Icons.notifications_outlined, size: 16),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        DateFormat('EEE, MMM d, yyyy — h:mm a').format(dt),
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ),
                    GestureDetector(
                      onTap: () => setState(() => _reminderTimes.remove(dt)),
                      child: Icon(
                        Icons.close,
                        size: 16,
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Future<void> _pickCustomReminder() async {
    // Default the date picker to the due date (if set) so the user doesn't
    // have to pick the same date twice.
    final initialDate = _dueDate ?? DateTime.now().add(const Duration(days: 1));
    final date = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 3650)),
      helpText: 'Select reminder date',
    );
    if (date == null || !mounted) return;

    final time = await showTimePicker(
      context: context,
      initialTime: const TimeOfDay(hour: 9, minute: 0),
      helpText: 'Select reminder time',
    );
    if (time == null || !mounted) return;

    final reminder = DateTime(
      date.year,
      date.month,
      date.day,
      time.hour,
      time.minute,
    );

    if (!reminder.isAfter(DateTime.now())) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Reminder time must be in the future')),
      );
      return;
    }

    // Warn if reminder is set AFTER the due date (it would fire too late).
    if (_dueDate != null && reminder.isAfter(_dueDate!)) {
      if (!mounted) return;
      final confirm = await showDialog<bool>(
        context: context,
        builder: (_) => AlertDialog(
          title: const Text('Reminder after due date?'),
          content: Text(
            'The reminder you picked (${TimeOfDay.fromDateTime(reminder).format(context)} '
            'on ${date.day}/${date.month}) is after the due date '
            '(${_dueDate!.day}/${_dueDate!.month}). '
            'You\'ll be reminded after the task is already due.\n\n'
            'Add it anyway?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Add anyway'),
            ),
          ],
        ),
      );
      if (confirm != true) return;
    }

    if (_reminderTimes.any((r) => r == reminder)) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('That reminder is already added')),
      );
      return;
    }

    setState(() {
      _reminderTimes.add(reminder);
      _reminderTimes.sort();
    });
  }

  // ── Reminder Only ─────────────────────────────────────────────────────────

  Widget _buildReminderOnlyToggle() {
    return Container(
      decoration: BoxDecoration(
        color: LifeFlowScreenTheme.tasks(context).elevatedCard,
        border: Border.all(color: Theme.of(context).dividerColor),
        borderRadius: BorderRadius.circular(14),
      ),
      child: SwitchListTile(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        title: const Text('Reminder Only'),
        subtitle: Text(
          _isReminderOnly
              ? 'You\'ll be notified — no completion tracking'
              : 'Toggle to skip completion tracking',
          style: Theme.of(context).textTheme.bodySmall,
        ),
        secondary: Icon(
          _isReminderOnly
              ? Icons.notifications_active
              : Icons.notifications_none,
          color: _isReminderOnly ? Theme.of(context).colorScheme.primary : null,
        ),
        value: _isReminderOnly,
        onChanged: (val) => setState(() => _isReminderOnly = val),
      ),
    );
  }

  // ── Priority ──────────────────────────────────────────────────────────────

  Widget _buildPriorityChips() {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: TaskPriority.values.map((p) {
        final isSelected = _priority == p;
        return ChoiceChip(
          avatar: Icon(
            _priorityIcon(p),
            size: 16,
            color: isSelected ? Colors.white : _priorityColor(p),
          ),
          label: Text(_priorityName(p)),
          selected: isSelected,
          onSelected: (_) => setState(() {
            _priority = p;
            _applySmartDefaults();
          }),
          selectedColor: _priorityColor(p),
          labelStyle: TextStyle(
            color: isSelected ? Colors.white : null,
            fontSize: 12,
          ),
        );
      }).toList(),
    );
  }

  // ── Recurring ─────────────────────────────────────────────────────────────

  Widget _buildRecurringSection() {
    return Theme(
      data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
      child: ExpansionTile(
        tilePadding: EdgeInsets.zero,
        childrenPadding: const EdgeInsets.only(bottom: 12),
        leading: Icon(
          Icons.repeat,
          color: _isRecurring ? Theme.of(context).colorScheme.primary : null,
        ),
        title: const Text(
          'Recurring',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
        ),
        subtitle: Text(
          _isRecurring ? _recurringSummary() : 'Not set',
          style: Theme.of(context).textTheme.bodySmall,
        ),
        children: [
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Enable Recurring'),
            value: _isRecurring,
            onChanged: (val) => setState(() => _isRecurring = val),
          ),
          if (_isRecurring) ...[
            const SizedBox(height: 4),
            const FormFieldLabel('Repeat'),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final t in RecurrenceType.values)
                  ChoiceChip(
                    label: Text(_recurrenceTypeName(t)),
                    selected: _recurrenceType == t,
                    showCheckmark: false,
                    selectedColor: LifeFlowPalette.brandEndOf(
                      context,
                    ).withValues(alpha: 0.16),
                    side: BorderSide(
                      color: _recurrenceType == t
                          ? LifeFlowPalette.brandEndOf(
                              context,
                            ).withValues(alpha: 0.5)
                          : Theme.of(context).dividerColor,
                    ),
                    labelStyle: TextStyle(
                      fontWeight: _recurrenceType == t
                          ? FontWeight.w800
                          : FontWeight.w500,
                      color: _recurrenceType == t
                          ? LifeFlowPalette.brandEndOf(context)
                          : null,
                    ),
                    onSelected: (_) {
                      HapticFeedback.selectionClick();
                      setState(() => _recurrenceType = t);
                    },
                  ),
              ],
            ),
            // Day-of-week multi-selector (only for weekly)
            if (_recurrenceType == RecurrenceType.weekly) ...[
              const SizedBox(height: 12),
              _buildDayOfWeekPicker(),
            ],
            const SizedBox(height: 12),
            Row(
              children: [
                const Text('Every'),
                const SizedBox(width: 12),
                SizedBox(
                  width: 80,
                  child: TextFormField(
                    initialValue: '$_recurrenceInterval',
                    decoration: const InputDecoration(isDense: true),
                    keyboardType: TextInputType.number,
                    onChanged: (v) => setState(
                      () => _recurrenceInterval = int.tryParse(v) ?? 1,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Text(
                  _recurrenceLabel(),
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
              ],
            ),
            const SizedBox(height: 12),
            // ── Ends: date picker ───────────────────────────────────────────
            ListTile(
              dense: true,
              contentPadding: EdgeInsets.zero,
              leading: Icon(
                Icons.event_busy,
                color: _recurrenceEndDate != null
                    ? Theme.of(context).colorScheme.primary
                    : null,
              ),
              title: Text(
                _recurrenceEndDate == null
                    ? 'No end date (repeats indefinitely)'
                    : 'Ends on ${DateFormat('EEE, MMM d, yyyy').format(_recurrenceEndDate!)}',
                style: Theme.of(context).textTheme.bodyMedium,
              ),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (_recurrenceEndDate != null)
                    IconButton(
                      icon: const Icon(Icons.clear, size: 18),
                      onPressed: () =>
                          setState(() => _recurrenceEndDate = null),
                      tooltip: 'Clear end date',
                    ),
                  const Icon(Icons.calendar_today, size: 18),
                ],
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
                side: BorderSide(color: Theme.of(context).dividerColor),
              ),
              onTap: () async {
                final date = await showDatePicker(
                  context: context,
                  initialDate:
                      _recurrenceEndDate ??
                      (_dueDate ?? DateTime.now()).add(
                        const Duration(days: 90),
                      ),
                  firstDate: (_dueDate ?? DateTime.now()).add(
                    const Duration(days: 1),
                  ),
                  lastDate: DateTime.now().add(const Duration(days: 3650)),
                  helpText: 'Repeat until this date',
                );
                if (date != null) setState(() => _recurrenceEndDate = date);
              },
            ),
            const SizedBox(height: 12),
            // ── Ends: max occurrences ───────────────────────────────────────
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                const Text('Max repeats'),
                const SizedBox(width: 12),
                SizedBox(
                  width: 80,
                  child: TextFormField(
                    initialValue: _recurrenceMaxOccurrences != null
                        ? '$_recurrenceMaxOccurrences'
                        : '',
                    decoration: const InputDecoration(
                      hintText: '∞',
                      isDense: true,
                    ),
                    keyboardType: TextInputType.number,
                    onChanged: (v) => setState(() {
                      final parsed = int.tryParse(v);
                      _recurrenceMaxOccurrences = (parsed != null && parsed > 0)
                          ? parsed
                          : null;
                    }),
                  ),
                ),
                const SizedBox(width: 12),
                Text(
                  _recurrenceMaxOccurrences == null
                      ? 'times (unlimited)'
                      : 'times',
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  // ── Sub-tasks ─────────────────────────────────────────────────────────────

  Widget _buildSubTasksSection() {
    final done = _subTasks.where((s) => s.isCompleted).length;

    return Theme(
      data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
      child: ExpansionTile(
        tilePadding: EdgeInsets.zero,
        childrenPadding: const EdgeInsets.only(bottom: 12),
        leading: Icon(
          Icons.checklist,
          color: _subTasks.isNotEmpty
              ? Theme.of(context).colorScheme.primary
              : null,
        ),
        title: const Text(
          'Sub-tasks',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
        ),
        subtitle: Text(
          _subTasks.isEmpty
              ? 'None added'
              : '$done/${_subTasks.length} completed',
          style: Theme.of(context).textTheme.bodySmall,
        ),
        children: [
          ..._subTasks.asMap().entries.map(
            (e) => ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Checkbox(
                value: e.value.isCompleted,
                onChanged: (v) {
                  setState(() => _subTasks[e.key].isCompleted = v ?? false);
                  _checkAllSubTasksDone();
                },
              ),
              title: Text(
                e.value.title,
                style: TextStyle(
                  decoration: e.value.isCompleted
                      ? TextDecoration.lineThrough
                      : null,
                ),
              ),
              trailing: IconButton(
                icon: Icon(
                  Icons.delete_outline,
                  size: 18,
                  color: Theme.of(context).colorScheme.error,
                ),
                onPressed: () => setState(() => _subTasks.removeAt(e.key)),
              ),
            ),
          ),
          Row(
            children: [
              Expanded(
                child: TextFormField(
                  controller: _subTaskController,
                  decoration: const InputDecoration(
                    hintText: 'Add sub-task...',
                    isDense: true,
                  ),
                  onFieldSubmitted: (_) => _addSubTask(),
                ),
              ),
              const SizedBox(width: 8),
              IconButton.filled(
                icon: const Icon(Icons.add),
                onPressed: _addSubTask,
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _addSubTask() {
    final title = _subTaskController.text.trim();
    if (title.isEmpty) return;
    setState(() {
      _subTasks.add(_SubTaskEntry(uid: _uuid.v4(), title: title));
      _subTaskController.clear();
    });
  }

  void _checkAllSubTasksDone() {
    if (_subTasks.isEmpty) return;
    final allDone = _subTasks.every((s) => s.isCompleted);
    if (!allDone) return;

    // Only prompt when editing an existing task that isn't already completed
    if (widget.task == null || widget.task!.isCompleted) return;

    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      final complete = await showDialog<bool>(
        context: context,
        builder: (_) => AlertDialog(
          title: const Text('All sub-tasks done!'),
          content: const Text('Mark this task as complete?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Not yet'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Complete'),
            ),
          ],
        ),
      );
      if (complete == true && mounted) {
        // Save with isCompleted = true
        final task = widget.task!;
        task
          ..title = _titleController.text.trim()
          ..description = _descriptionController.text.isEmpty
              ? null
              : _descriptionController.text
          ..priority = _priority
          ..taskType = _taskType
          ..isReminderOnly = _isReminderOnly
          ..dueDate = _dueDate
          ..reminderTimes = _reminderTimes
          ..isRecurring = _isRecurring
          ..recurrenceType = _recurrenceType
          ..recurrenceInterval = _recurrenceInterval
          ..recurrenceEndDate = _recurrenceEndDate
          ..recurrenceMaxOccurrences = _recurrenceMaxOccurrences
          ..subTasks = _subTasks
              .map(
                (s) => SubTask()
                  ..uid = s.uid
                  ..title = s.title
                  ..isCompleted = s.isCompleted,
              )
              .toList()
          ..isCompleted = true
          ..completedAt = DateTime.now();
        final repo = TaskRepository();
        if (widget.updateFuture) {
          await repo.updateThisAndFuture(task);
        } else {
          await repo.update(task);
        }
        if (!mounted) return;
        Navigator.pop(context, true);
      }
    });
  }

  // ── Section wrapper ───────────────────────────────────────────────────────

  Widget _buildSection(String label, Widget child) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [FormFieldLabel(label), child],
    );
  }

  // ── Static helpers ────────────────────────────────────────────────────────

  static IconData _typeIcon(TaskType type) {
    switch (type) {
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

  static String _typeName(TaskType type) {
    switch (type) {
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

  IconData _priorityIcon(TaskPriority p) {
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

  String _priorityName(TaskPriority p) {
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

  Color _priorityColor(TaskPriority p) {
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

  String _recurringSummary() {
    if (_recurrenceType == RecurrenceType.weekly &&
        _recurrenceDays.length > 1) {
      const names = {
        1: 'Mon',
        2: 'Tue',
        3: 'Wed',
        4: 'Thu',
        5: 'Fri',
        6: 'Sat',
        7: 'Sun',
      };
      final sorted = [..._recurrenceDays]..sort();
      final dayNames = sorted.map((d) => names[d] ?? '?').join(', ');
      return 'Every $dayNames';
    }
    return 'Every ${_recurrenceInterval > 1 ? '$_recurrenceInterval ' : ''}${_recurrenceLabel()}';
  }

  Widget _buildDayOfWeekPicker() {
    const days = [
      (1, 'Mon'),
      (2, 'Tue'),
      (3, 'Wed'),
      (4, 'Thu'),
      (5, 'Fri'),
      (6, 'Sat'),
      (7, 'Sun'),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Repeat on', style: Theme.of(context).textTheme.bodySmall),
        const SizedBox(height: 6),
        Wrap(
          spacing: 6,
          children: days.map((e) {
            final (num, label) = e;
            final selected = _recurrenceDays.contains(num);
            return FilterChip(
              label: Text(label),
              selected: selected,
              onSelected: (v) => setState(() {
                if (v) {
                  _recurrenceDays.add(num);
                  _recurrenceDays.sort();
                } else {
                  _recurrenceDays.remove(num);
                }
              }),
            );
          }).toList(),
        ),
        if (_recurrenceDays.isEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(
              'No days selected — uses due date\'s day of week',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ),
        const SizedBox(height: 6),
        // Quick presets
        Wrap(
          spacing: 6,
          children: [
            ActionChip(
              label: const Text('Weekdays'),
              onPressed: () =>
                  setState(() => _recurrenceDays = [1, 2, 3, 4, 5]),
            ),
            ActionChip(
              label: const Text('Weekend'),
              onPressed: () => setState(() => _recurrenceDays = [6, 7]),
            ),
            ActionChip(
              label: const Text('Mon/Wed/Fri'),
              onPressed: () => setState(() => _recurrenceDays = [1, 3, 5]),
            ),
            ActionChip(
              label: const Text('Tue/Thu'),
              onPressed: () => setState(() => _recurrenceDays = [2, 4]),
            ),
          ],
        ),
      ],
    );
  }

  String _recurrenceTypeName(RecurrenceType t) {
    switch (t) {
      case RecurrenceType.daily:
        return 'Daily';
      case RecurrenceType.weekly:
        return 'Weekly';
      case RecurrenceType.biweekly:
        return 'Bi-weekly';
      case RecurrenceType.monthly:
        return 'Monthly';
      case RecurrenceType.yearly:
        return 'Yearly';
    }
  }

  String _recurrenceLabel() {
    switch (_recurrenceType) {
      case RecurrenceType.daily:
        return _recurrenceInterval == 1 ? 'day' : 'days';
      case RecurrenceType.weekly:
        return _recurrenceInterval == 1 ? 'week' : 'weeks';
      case RecurrenceType.biweekly:
        return _recurrenceInterval == 1 ? '2 weeks' : 'bi-weeks';
      case RecurrenceType.monthly:
        return _recurrenceInterval == 1 ? 'month' : 'months';
      case RecurrenceType.yearly:
        return _recurrenceInterval == 1 ? 'year' : 'years';
    }
  }
}
