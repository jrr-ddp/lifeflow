import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:uuid/uuid.dart';
import '../../data/models/task_item.dart';
import '../../data/repositories/task_repository.dart';
import '../../core/utils/error_handler.dart';
import '../../core/utils/validators.dart';
import 'nlp_task_parser.dart';
import 'reminder_time_suggestions.dart';

// Helper wrapper for mutable sub-task entries in the form
class _SubTaskEntry {
  final String uid;
  String title;
  bool isCompleted;
  _SubTaskEntry({required this.uid, required this.title, this.isCompleted = false});
}

class AddEditTaskScreen extends ConsumerStatefulWidget {
  final TaskItem? task;

  const AddEditTaskScreen({super.key, this.task});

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

  void _applyReminderOffsets(List<Duration> offsets) {
    if (_dueDate == null) return;
    for (final offset in offsets) {
      final base = _dueDate!.subtract(offset);
      final dt = DateTime(base.year, base.month, base.day, 9, 0);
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

    return Scaffold(
      appBar: AppBar(title: Text(isEdit ? 'Edit Task' : 'Add Task')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _buildTitleField(),
              if (_nlpResult != null) _buildNlpSuggestionCard(),
              const SizedBox(height: 16),
              _buildDescriptionField(),
              const SizedBox(height: 16),
              _buildSection('Task Type', _buildTaskTypeChips()),
              const SizedBox(height: 16),
              _buildDueDatePicker(),
              if (_dueDate != null) ...[
                const SizedBox(height: 16),
                _buildReminderTimesSection(),
              ],
              const SizedBox(height: 16),
              _buildReminderOnlyToggle(),
              const SizedBox(height: 16),
              _buildSection('Priority', _buildPriorityChips()),
              const SizedBox(height: 8),
              _buildRecurringSection(),
              const SizedBox(height: 8),
              _buildSubTasksSection(),
              const SizedBox(height: 24),
              FilledButton(
                onPressed: _loading ? null : _saveTask,
                child: _loading
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : Text(isEdit ? 'Update Task' : 'Save Task'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ── Title + NLP ───────────────────────────────────────────────────────────

  Widget _buildTitleField() {
    return TextFormField(
      controller: _titleController,
      decoration: const InputDecoration(
        labelText: 'Task Title',
        hintText: 'What needs to be done?',
        border: OutlineInputBorder(),
        prefixIcon: Icon(Icons.task_alt),
        helperText: 'Tip: Type "birthday tomorrow" or "urgent meeting" for smart suggestions',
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
      chips.add(_nlpChip(
        Icons.calendar_today,
        DateFormat('MMM d, yyyy').format(r.suggestedDate!),
        Colors.blue,
      ));
    }
    if (r.suggestedType != null) {
      chips.add(_nlpChip(
        _typeIcon(r.suggestedType!),
        _typeName(r.suggestedType!),
        Colors.green,
      ));
    }
    if (r.suggestedPriority != null) {
      chips.add(_nlpChip(
        Icons.flag,
        _priorityName(r.suggestedPriority!),
        _priorityColor(r.suggestedPriority!),
      ));
    }
    if (r.suggestedReminderOnly == true) {
      chips.add(_nlpChip(Icons.notifications, 'Reminder Only', Colors.orange));
    }

    return Container(
      margin: const EdgeInsets.only(top: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.primaryContainer.withValues(alpha: 0.3),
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
    return TextFormField(
      controller: _descriptionController,
      decoration: const InputDecoration(
        labelText: 'Description (Optional)',
        hintText: 'Add more details...',
        border: OutlineInputBorder(),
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
        return ChoiceChip(
          avatar: Icon(
            _typeIcon(type),
            size: 16,
            color: isSelected
                ? Theme.of(context).colorScheme.onPrimary
                : Theme.of(context).colorScheme.onSurfaceVariant,
          ),
          label: Text(_typeName(type)),
          selected: isSelected,
          onSelected: (_) => setState(() {
            _taskType = type;
            _applySmartDefaults();
          }),
          selectedColor: Theme.of(context).colorScheme.primary,
          labelStyle: TextStyle(
            color: isSelected ? Theme.of(context).colorScheme.onPrimary : null,
            fontSize: 12,
          ),
        );
      }).toList(),
    );
  }

  // ── Due Date ──────────────────────────────────────────────────────────────

  Widget _buildDueDatePicker() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Text(
              'Due Date',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
            ),
            const SizedBox(width: 8),
            Text(
              '(Optional)',
              style: TextStyle(fontSize: 14, color: Colors.grey[600]),
            ),
          ],
        ),
        const SizedBox(height: 8),
        ListTile(
          dense: true,
          title: Text(
            _dueDate == null
                ? 'No due date set'
                : DateFormat('EEE, MMM d, yyyy').format(_dueDate!),
          ),
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (_dueDate != null)
                IconButton(
                  icon: const Icon(Icons.clear, size: 18),
                  onPressed: () => setState(() {
                    _dueDate = null;
                    _reminderTimes.clear();
                  }),
                  tooltip: 'Clear date',
                ),
              const Icon(Icons.calendar_today),
            ],
          ),
          onTap: () async {
            final date = await showDatePicker(
              context: context,
              initialDate: _dueDate ?? DateTime.now(),
              firstDate: DateTime.now(),
              lastDate: DateTime.now().add(const Duration(days: 3650)),
            );
            if (date != null) {
              setState(() {
                _dueDate = date;
                _applySmartDefaults();
              });
            }
          },
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8),
            side: BorderSide(color: Theme.of(context).colorScheme.outline),
          ),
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
                  padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
                  decoration: BoxDecoration(
                    color: selected
                        ? color.withValues(alpha: 0.15)
                        : Theme.of(context).colorScheme.surfaceContainerHighest.withValues(alpha: 0.5),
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
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(fontSize: 10),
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
                  avatar: Icon(
                    alreadyAdded ? Icons.check : opt.icon,
                    size: 14,
                  ),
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
                  label: const Text('Smart defaults',
                      style: TextStyle(fontSize: 12)),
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
            Text(
              'Scheduled:',
              style: Theme.of(context).textTheme.labelMedium,
            ),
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
      date.year, date.month, date.day, time.hour, time.minute,
    );

    if (!reminder.isAfter(DateTime.now())) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Reminder time must be in the future')),
      );
      return;
    }

    if (_reminderTimes.any((r) => r == reminder)) {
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
        border: Border.all(color: Theme.of(context).colorScheme.outline),
        borderRadius: BorderRadius.circular(8),
      ),
      child: SwitchListTile(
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
          color: _isReminderOnly
              ? Theme.of(context).colorScheme.primary
              : null,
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
          color: _isRecurring
              ? Theme.of(context).colorScheme.primary
              : null,
        ),
        title: const Text(
          'Recurring',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
        ),
        subtitle: Text(
          _isRecurring
              ? 'Every ${_recurrenceInterval > 1 ? '$_recurrenceInterval ' : ''}${_recurrenceLabel()}'
              : 'Not set',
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
            DropdownButtonFormField<RecurrenceType>(
              initialValue: _recurrenceType,
              decoration: const InputDecoration(
                labelText: 'Repeat',
                border: OutlineInputBorder(),
                isDense: true,
              ),
              items: RecurrenceType.values
                  .map(
                    (t) => DropdownMenuItem(
                      value: t,
                      child: Text(_recurrenceTypeName(t)),
                    ),
                  )
                  .toList(),
              onChanged: (v) => setState(() => _recurrenceType = v!),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                const Text('Every'),
                const SizedBox(width: 12),
                SizedBox(
                  width: 80,
                  child: TextFormField(
                    initialValue: '$_recurrenceInterval',
                    decoration: const InputDecoration(
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                    keyboardType: TextInputType.number,
                    onChanged: (v) =>
                        setState(() => _recurrenceInterval = int.tryParse(v) ?? 1),
                  ),
                ),
                const SizedBox(width: 12),
                Text(
                  _recurrenceLabel(),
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
                onPressed: () =>
                    setState(() => _subTasks.removeAt(e.key)),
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
                    border: OutlineInputBorder(),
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
          ..subTasks = _subTasks
              .map((s) => SubTask()
                ..uid = s.uid
                ..title = s.title
                ..isCompleted = s.isCompleted)
              .toList()
          ..isCompleted = true
          ..completedAt = DateTime.now();
        await TaskRepository().update(task);
        if (!mounted) return;
        Navigator.pop(context, true);
      }
    });
  }

  // ── Section wrapper ───────────────────────────────────────────────────────

  Widget _buildSection(String label, Widget child) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w500)),
        const SizedBox(height: 8),
        child,
      ],
    );
  }

  // ── Static helpers ────────────────────────────────────────────────────────

  static IconData _typeIcon(TaskType type) {
    switch (type) {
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

  static String _typeName(TaskType type) {
    switch (type) {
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

  IconData _priorityIcon(TaskPriority p) {
    switch (p) {
      case TaskPriority.low:    return Icons.keyboard_double_arrow_down;
      case TaskPriority.medium: return Icons.drag_handle;
      case TaskPriority.high:   return Icons.keyboard_double_arrow_up;
      case TaskPriority.urgent: return Icons.warning_amber;
    }
  }

  String _priorityName(TaskPriority p) {
    switch (p) {
      case TaskPriority.low:    return 'Low';
      case TaskPriority.medium: return 'Medium';
      case TaskPriority.high:   return 'High';
      case TaskPriority.urgent: return 'Urgent';
    }
  }

  Color _priorityColor(TaskPriority p) {
    switch (p) {
      case TaskPriority.low:    return Colors.blueGrey;
      case TaskPriority.medium: return Colors.orange;
      case TaskPriority.high:   return Colors.deepOrange;
      case TaskPriority.urgent: return Colors.red;
    }
  }

  String _recurrenceTypeName(RecurrenceType t) {
    switch (t) {
      case RecurrenceType.daily:     return 'Daily';
      case RecurrenceType.weekly:    return 'Weekly';
      case RecurrenceType.biweekly:  return 'Bi-weekly';
      case RecurrenceType.monthly:   return 'Monthly';
      case RecurrenceType.yearly:    return 'Yearly';
    }
  }

  String _recurrenceLabel() {
    switch (_recurrenceType) {
      case RecurrenceType.daily:     return _recurrenceInterval == 1 ? 'day' : 'days';
      case RecurrenceType.weekly:    return _recurrenceInterval == 1 ? 'week' : 'weeks';
      case RecurrenceType.biweekly:  return _recurrenceInterval == 1 ? '2 weeks' : 'bi-weeks';
      case RecurrenceType.monthly:   return _recurrenceInterval == 1 ? 'month' : 'months';
      case RecurrenceType.yearly:    return _recurrenceInterval == 1 ? 'year' : 'years';
    }
  }
}

