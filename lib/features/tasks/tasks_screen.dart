import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:lifeflow/app/theme/lifeflow_theme.dart';
import 'package:lifeflow/features/tasks/add_edit_task_screen.dart';
import 'package:lifeflow/features/tasks/task_calendar_screen.dart';
import 'package:lifeflow/features/tasks/task_templates_data.dart';
import 'package:lifeflow/features/tasks/recurring_task_delete_sheet.dart';
import 'package:lifeflow/features/tasks/manage_recurring_tasks_screen.dart';

import '../../core/widgets/floating_nav_bar.dart';
import '../../core/utils/task_skip_label.dart';
import '../../core/widgets/lifeflow_fab.dart';
import '../../core/widgets/swipeable_widgets.dart';
import '../../data/models/task_item.dart';
import '../../data/repositories/task_repository.dart';
import '../dashboard/dashboard_conroller.dart';
import 'tasks_controller.dart';
import 'package:lifeflow/core/widgets/module_header.dart';

enum _DateRange { all, today, week, month, lastMonth, custom }

class TasksScreen extends ConsumerStatefulWidget {
  const TasksScreen({super.key});

  @override
  ConsumerState<TasksScreen> createState() => _TasksScreenState();
}

class _TasksScreenState extends ConsumerState<TasksScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final _searchController = TextEditingController();
  bool _searchActive = false;
  _DateRange _dateFilter = _DateRange.all;
  DateTimeRange? _customDateRange;
  bool _showAllCompleted = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 5, vsync: this);
    Future.microtask(() => ref.read(tasksProvider.notifier).loadData());
  }

  @override
  void dispose() {
    _tabController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  // ── Build ─────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(tasksProvider);
    final colors = LifeFlowScreenTheme.tasks(context);
    final filterActive = state.filter.isActive;

    return Scaffold(
      resizeToAvoidBottomInset: false,
      backgroundColor: colors.body,
      appBar: AppBar(
        backgroundColor: colors.header,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        toolbarHeight: kModuleToolbarHeight,
        titleSpacing: 16,
        title: ModuleTitle(
          icon: Icons.task_alt_rounded,
          color: LifeFlowPalette.brandEndOf(context),
          title: 'Tasks',
          subtitle: 'Plan your day',
        ),
        actions: [
          HeaderAction(
            icon: _searchActive
                ? Icons.search_off_rounded
                : Icons.search_rounded,
            tooltip: 'Search tasks',
            active: _searchActive,
            onPressed: () => setState(() {
              _searchActive = !_searchActive;
              if (!_searchActive) _searchController.clear();
            }),
          ),
          HeaderAction(
            icon: Icons.tune_rounded,
            tooltip: 'Filter tasks',
            active: filterActive,
            showDot: filterActive,
            onPressed: () => _showFilterSheet(context, state),
          ),
          HeaderAction(
            icon: Icons.calendar_month_rounded,
            tooltip: 'Calendar view',
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const TaskCalendarScreen()),
            ),
          ),
          // Less used: date range and recurring series, in a menu.
          Builder(
            builder: (buttonContext) => HeaderAction(
              icon: Icons.more_vert_rounded,
              tooltip: 'More',
              showDot: _dateFilter != _DateRange.all,
              onPressed: () => _showMoreMenu(buttonContext),
            ),
          ),
          const SizedBox(width: 10),
        ],
        bottom: TabBar(
          controller: _tabController,
          isScrollable: false,
          tabAlignment: TabAlignment.fill,
          dividerColor: Colors.transparent,
          labelColor: Theme.of(context).colorScheme.primary,
          unselectedLabelColor: Theme.of(context).textTheme.bodySmall?.color,
          indicatorColor: Theme.of(context).colorScheme.primary,
          tabs: [
            _tab(Icons.today, state.rawTodayCount, 'Today'),
            _tab(Icons.upcoming, state.upcomingTasks.length, 'Upcoming'),
            _tab(Icons.warning, state.rawOverdueCount, 'Overdue', isError: true),
            _tab(Icons.event_busy, state.noDateTasks.length, 'No Date'),
            _tab(Icons.check_circle, state.completedTasks.length, 'Completed'),
          ],
        ),
      ),
      body: state.isLoading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                if (filterActive) _buildFilterBanner(state),
                _buildSearchBar(),
                if (_dateFilter != _DateRange.all) _buildDateFilterChip(),
                Expanded(
                  child: TabBarView(
                    controller: _tabController,
                    children: [
                      _buildList(_filterTasks(state.todayTasks), 'today'),
                      _buildList(_filterTasks(state.upcomingTasks), 'upcoming'),
                      _buildList(_filterTasks(state.overdueTasks), 'overdue'),
                      _buildList(_filterTasks(state.noDateTasks), 'nodate'),
                      _buildCompletedList(state),
                    ],
                  ),
                ),
              ],
            ),
      floatingActionButtonLocation: NavBarInset.fabLocation(context),
      floatingActionButton: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          // Template FAB
          LifeFlowFab(
            key: const ValueKey('template_fab'),
            small: true,
            icon: Icons.view_list_outlined,
            tooltip: 'Use template',
            onPressed: () => _showTemplatesSheet(context),
          ),
          const SizedBox(height: 12),
          // Add task FAB
          LifeFlowFab(
            key: const ValueKey('add_fab'),
            icon: Icons.add,
            label: 'Add Task',
            onPressed: () => _openAddTask(context),
          ),
        ],
      ),
    );
  }

  Tab _tab(IconData icon, int count, String label, {bool isError = false}) {
    if (count == 0) {
      return Tab(icon: Tooltip(message: label, child: Icon(icon)));
    }
    return Tab(
      icon: Tooltip(
        message: label,
        child: Badge(
          label: Text('$count'),
          backgroundColor: isError ? Theme.of(context).colorScheme.error : null,
          child: Icon(icon),
        ),
      ),
    );
  }

  DateTimeRange? get _activeDateRange {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    switch (_dateFilter) {
      case _DateRange.all:
        return null;
      case _DateRange.today:
        return DateTimeRange(
          start: today,
          end: DateTime(today.year, today.month, today.day, 23, 59, 59),
        );
      case _DateRange.week:
        final weekStart = today.subtract(Duration(days: today.weekday - 1));
        return DateTimeRange(start: weekStart, end: now);
      case _DateRange.month:
        return DateTimeRange(start: DateTime(now.year, now.month, 1), end: now);
      case _DateRange.lastMonth:
        return DateTimeRange(
          start: DateTime(now.year, now.month - 1, 1),
          end: DateTime(now.year, now.month, 0, 23, 59, 59),
        );
      case _DateRange.custom:
        return _customDateRange;
    }
  }

  bool _inDateRange(DateTime? date) {
    final range = _activeDateRange;
    if (range == null) return true;
    if (date == null) return false;
    return !date.isBefore(range.start) && !date.isAfter(range.end);
  }

  String get _dateFilterLabel {
    switch (_dateFilter) {
      case _DateRange.all:
        return 'All Time';
      case _DateRange.today:
        return 'Today';
      case _DateRange.week:
        return 'This Week';
      case _DateRange.month:
        return 'This Month';
      case _DateRange.lastMonth:
        return 'Last Month';
      case _DateRange.custom:
        final r = _customDateRange;
        if (r == null) return 'Custom';
        return '${DateFormat('dd/MM/yy').format(r.start)} – ${DateFormat('dd/MM/yy').format(r.end)}';
    }
  }

  String _labelForDateRange(_DateRange r) {
    switch (r) {
      case _DateRange.all:
        return 'All Time';
      case _DateRange.today:
        return 'Today';
      case _DateRange.week:
        return 'This Week';
      case _DateRange.month:
        return 'This Month';
      case _DateRange.lastMonth:
        return 'Last Month';
      case _DateRange.custom:
        return 'Custom';
    }
  }

  /// The ⋮ menu in the top bar: date range filter and recurring series.
  Future<void> _showMoreMenu(BuildContext buttonContext) async {
    final box = buttonContext.findRenderObject() as RenderBox;
    final overlay =
        Overlay.of(buttonContext).context.findRenderObject() as RenderBox;
    final position = RelativeRect.fromRect(
      Rect.fromPoints(
        box.localToGlobal(box.size.bottomLeft(Offset.zero), ancestor: overlay),
        box.localToGlobal(box.size.bottomRight(Offset.zero), ancestor: overlay),
      ),
      Offset.zero & overlay.size,
    );
    final dateOn = _dateFilter != _DateRange.all;
    final choice = await showMenu<String>(
      context: context,
      position: position,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      items: [
        PopupMenuItem(
          value: 'date',
          child: ListTile(
            contentPadding: EdgeInsets.zero,
            leading: Icon(
              Icons.date_range_rounded,
              color: dateOn ? LifeFlowPalette.brandEndOf(context) : null,
            ),
            title: const Text('Filter by date'),
            subtitle: dateOn ? const Text('On') : null,
          ),
        ),
        const PopupMenuItem(
          value: 'recurring',
          child: ListTile(
            contentPadding: EdgeInsets.zero,
            leading: Icon(Icons.repeat_rounded),
            title: Text('Manage recurring tasks'),
          ),
        ),
      ],
    );
    if (!mounted) return;
    if (choice == 'date') {
      _showDateFilterSheet(context);
    } else if (choice == 'recurring') {
      await Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const ManageRecurringTasksScreen()),
      );
      if (mounted) {
        ref.read(tasksProvider.notifier).loadData();
        ref.read(dashboardProvider.notifier).loadDashboard();
      }
    }
  }

  void _showDateFilterSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Filter by Date',
                  style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 16),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: _DateRange.values
                    .where((r) => r != _DateRange.custom)
                    .map(
                      (r) => ChoiceChip(
                        label: Text(_labelForDateRange(r)),
                        selected: _dateFilter == r,
                        onSelected: (_) {
                          setState(() {
                            _dateFilter = r;
                            _showAllCompleted = false;
                          });
                          Navigator.pop(ctx);
                        },
                      ),
                    )
                    .toList(),
              ),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  icon: const Icon(Icons.calendar_today, size: 18),
                  label: const Text('Custom Range…'),
                  onPressed: () async {
                    Navigator.pop(ctx);
                    final range = await showDateRangePicker(
                      context: context,
                      firstDate: DateTime(2020),
                      lastDate: DateTime(2030),
                      initialDateRange: _customDateRange,
                    );
                    if (range != null) {
                      setState(() {
                        _customDateRange = range;
                        _dateFilter = _DateRange.custom;
                        _showAllCompleted = false;
                      });
                    }
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDateFilterChip() {
    return Container(
      color: Theme.of(context)
          .colorScheme
          .primaryContainer
          .withValues(alpha: 0.4),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: Row(
        children: [
          Icon(Icons.date_range,
              size: 16, color: Theme.of(context).colorScheme.primary),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              _dateFilterLabel,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Theme.of(context).colorScheme.primary,
                  ),
            ),
          ),
          TextButton(
            onPressed: () => setState(() {
              _dateFilter = _DateRange.all;
              _customDateRange = null;
              _showAllCompleted = false;
            }),
            style: TextButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            child: const Text('Clear', style: TextStyle(fontSize: 12)),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchBar() {
    return AnimatedSize(
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeInOut,
      alignment: Alignment.topCenter,
      child: _searchActive
          ? Padding(
              padding: const EdgeInsets.fromLTRB(8, 6, 8, 4),
              child: TextField(
                controller: _searchController,
                autofocus: true,
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(
                  hintText: 'Search tasks…',
                  prefixIcon: const Icon(Icons.search, size: 20),
                  suffixIcon: _searchController.text.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.close, size: 18),
                          onPressed: () {
                            _searchController.clear();
                            setState(() {});
                          },
                        )
                      : null,
                  filled: true,
                  fillColor: Theme.of(context).colorScheme.surfaceContainerHighest,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide.none,
                  ),
                  contentPadding: const EdgeInsets.symmetric(vertical: 0),
                ),
              ),
            )
          : const SizedBox.shrink(),
    );
  }

  List<TaskItem> _filterTasks(List<TaskItem> tasks) {
    final query = _searchController.text.toLowerCase().trim();
    return tasks.where((t) {
      if (query.isNotEmpty) {
        final titleMatch = t.title.toLowerCase().contains(query);
        final descMatch = t.description?.toLowerCase().contains(query) ?? false;
        if (!titleMatch && !descMatch) return false;
      }
      return _inDateRange(t.dueDate);
    }).toList();
  }

  // ── Filter banner ─────────────────────────────────────────────────────────

  Widget _buildFilterBanner(TasksState state) {
    return Container(
      color: Theme.of(context).colorScheme.primaryContainer.withValues(alpha: 0.4),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: Row(
        children: [
          Icon(
            Icons.filter_list,
            size: 16,
            color: Theme.of(context).colorScheme.primary,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              _filterDescription(state.filter),
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Theme.of(context).colorScheme.primary,
              ),
            ),
          ),
          TextButton(
            onPressed: () => ref.read(tasksProvider.notifier).clearFilter(),
            style: TextButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            child: const Text('Clear', style: TextStyle(fontSize: 12)),
          ),
        ],
      ),
    );
  }

  String _filterDescription(TaskFilterState f) {
    final parts = <String>[];
    if (f.remindersOnly) parts.add('Reminders only');
    if (f.selectedTypes.isNotEmpty) {
      parts.add(f.selectedTypes.map(_typeName).join(', '));
    }
    if (f.selectedPriorities.isNotEmpty) {
      parts.add(f.selectedPriorities.map(_priorityName).join(', '));
    }
    return 'Filters: ${parts.join(' • ')}';
  }

  // ── Filter bottom sheet ───────────────────────────────────────────────────

  void _showFilterSheet(BuildContext ctx, TasksState state) {
    var filter = state.filter;

    showModalBottomSheet(
      context: ctx,
      isScrollControlled: true,
      builder: (_) => StatefulBuilder(
        builder: (ctx2, setModal) => DraggableScrollableSheet(
          initialChildSize: 0.6,
          minChildSize: 0.4,
          maxChildSize: 0.9,
          expand: false,
          builder: (_, sc) => SingleChildScrollView(
            controller: sc,
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      'Filter Tasks',
                      style: Theme.of(ctx2).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const Spacer(),
                    TextButton(
                      onPressed: () {
                        setModal(() => filter = TaskFilterState.empty);
                      },
                      child: const Text('Reset'),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // Reminders only
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Reminders only'),
                  value: filter.remindersOnly,
                  onChanged: (v) => setModal(
                    () => filter = filter.copyWith(remindersOnly: v),
                  ),
                ),

                const Divider(height: 24),
                Text(
                  'Task Type',
                  style: Theme.of(ctx2).textTheme.labelLarge,
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: TaskType.values.map((t) {
                    final sel = filter.selectedTypes.contains(t);
                    return FilterChip(
                      avatar: Icon(_typeIcon(t), size: 14),
                      label: Text(_typeName(t), style: const TextStyle(fontSize: 12)),
                      selected: sel,
                      onSelected: (v) {
                        final next = Set<TaskType>.from(filter.selectedTypes);
                        v ? next.add(t) : next.remove(t);
                        setModal(() => filter = filter.copyWith(selectedTypes: next));
                      },
                    );
                  }).toList(),
                ),

                const Divider(height: 24),
                Text(
                  'Priority',
                  style: Theme.of(ctx2).textTheme.labelLarge,
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: TaskPriority.values.map((p) {
                    final sel = filter.selectedPriorities.contains(p);
                    return FilterChip(
                      avatar: Icon(
                        _priorityIcon(p),
                        size: 14,
                        color: _priorityColor(p),
                      ),
                      label: Text(_priorityName(p), style: const TextStyle(fontSize: 12)),
                      selected: sel,
                      onSelected: (v) {
                        final next = Set<TaskPriority>.from(filter.selectedPriorities);
                        v ? next.add(p) : next.remove(p);
                        setModal(
                          () => filter = filter.copyWith(selectedPriorities: next),
                        );
                      },
                    );
                  }).toList(),
                ),

                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: () {
                      ref.read(tasksProvider.notifier).updateFilter(filter);
                      Navigator.pop(ctx2);
                    },
                    child: const Text('Apply Filters'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ── Templates bottom sheet ────────────────────────────────────────────────

  void _showTemplatesSheet(BuildContext ctx) {
    showModalBottomSheet(
      context: ctx,
      isScrollControlled: true,
      builder: (_) => DraggableScrollableSheet(
        initialChildSize: 0.65,
        minChildSize: 0.4,
        maxChildSize: 0.95,
        expand: false,
        builder: (ctx2, sc) => Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
              child: Row(
                children: [
                  Text(
                    'Task Templates',
                    style: Theme.of(ctx2).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const Spacer(),
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.pop(ctx2),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView.builder(
                controller: sc,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                itemCount: TaskTemplatesData.templates.length,
                itemBuilder: (_, i) {
                  final tmpl = TaskTemplatesData.templates[i];
                  return Card(
                    margin: const EdgeInsets.only(bottom: 10),
                    child: ListTile(
                      leading: CircleAvatar(
                        backgroundColor: tmpl.color.withValues(alpha: 0.15),
                        child: Icon(tmpl.icon, color: tmpl.color, size: 20),
                      ),
                      title: Text(tmpl.name),
                      subtitle: Text(
                        tmpl.description,
                        style: const TextStyle(fontSize: 12),
                      ),
                      trailing: FilledButton.tonal(
                        style: FilledButton.styleFrom(
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          minimumSize: const Size(0, 36),
                          textStyle: const TextStyle(fontSize: 12),
                        ),
                        onPressed: () {
                          Navigator.pop(ctx2);
                          _applyTemplate(tmpl);
                        },
                        child: const Text('Use'),
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _applyTemplate(TaskTemplate template) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: Text('Use "${template.name}"?'),
        content: Text(
          'This will create ${template.items.length} tasks from the template.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Create Tasks'),
          ),
        ],
      ),
    );
    if (confirm != true) return;

    final repo = TaskRepository();
    final now = DateTime.now();
    for (final item in template.items) {
      final task = TaskItem()
        ..title = item.title
        ..description = item.description
        ..priority = item.priority
        ..taskType = item.type
        ..isCompleted = false
        ..dueDate = item.dueDaysFromNow != null
            ? DateTime(now.year, now.month, now.day + item.dueDaysFromNow!)
            : null;
      await repo.create(task);
    }
    ref.read(tasksProvider.notifier).loadData();
    ref.read(dashboardProvider.notifier).loadDashboard();
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            '${template.items.length} tasks created from "${template.name}"',
          ),
        ),
      );
    }
  }

  // ── Add task navigation ───────────────────────────────────────────────────

  Future<void> _openAddTask(BuildContext ctx) async {
    final result = await Navigator.push(
      ctx,
      MaterialPageRoute(builder: (_) => const AddEditTaskScreen()),
    );
    if (result == true) {
      ref.read(tasksProvider.notifier).loadData();
      ref.read(dashboardProvider.notifier).loadDashboard();
    }
  }

  // ── List builder ──────────────────────────────────────────────────────────

  Widget _buildList(List<TaskItem> tasks, String type) {
    if (tasks.isEmpty) {
      return Center(
        child: Container(
          margin: const EdgeInsets.all(24),
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: LifeFlowScreenTheme.tasks(context).card,
            borderRadius: BorderRadius.circular(LifeFlowTheme.radius),
            border: Border.all(color: Theme.of(context).dividerColor),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                _emptyIcon(type),
                size: 52,
                color: Theme.of(context).textTheme.bodySmall?.color,
              ),
              const SizedBox(height: 12),
              Text(
                _emptyMessage(type),
                style: Theme.of(context).textTheme.bodyMedium,
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: () => ref.read(tasksProvider.notifier).loadData(),
      child: ListView.builder(
        padding: EdgeInsets.fromLTRB(8, 8, 8, 8 + navListBottomSpace(context)),
        physics: const AlwaysScrollableScrollPhysics(),
        itemCount: tasks.length,
        itemBuilder: (_, i) {
          final task = tasks[i];
          // Any active (non-completed) task can be skipped.
          final canSkip = !task.isCompleted;
          return AnimatedCard(
            index: i,
            child: SwipeableListItem(
              itemName: task.title,
              onDelete: () {
                HapticFeedback.mediumImpact();
                _showDeleteOptions(task);
              },
              onSkip: canSkip
                  ? () {
                      HapticFeedback.mediumImpact();
                      _showSkipOptions(task);
                    }
                  : null,
              child: _buildCard(task, type),
            ),
          );
        },
      ),
    );
  }

  // ── Task card ─────────────────────────────────────────────────────────────

  Widget _buildCard(TaskItem task, String type) {
    final isOverdue = type == 'overdue';
    final isCompleted = task.isCompleted;
    final isSkipped = task.isSkipped;
    final isUrgent = task.priority == TaskPriority.urgent;

    final completedColor = Theme.of(context).brightness == Brightness.dark
        ? LifeFlowPalette.darkSuccess
        : LifeFlowPalette.lightSuccess;

    const skippedColor = Colors.orange;
    final overdueColor = Theme.of(context).colorScheme.error;
    final urgentColor = Colors.red;

    final accentColor = isOverdue
        ? overdueColor
        : isSkipped
            ? skippedColor
            : isCompleted
                ? completedColor
                : isUrgent
                    ? urgentColor
                    : Theme.of(context).colorScheme.primary;

    final daysOverdue = (isOverdue && task.dueDate != null)
        ? DateTime.now().difference(task.dueDate!).inDays
        : 0;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      decoration: BoxDecoration(
        color: LifeFlowScreenTheme.tasks(context).card,
        borderRadius: BorderRadius.circular(LifeFlowTheme.radius),
        border: Border.all(
          color: isUrgent && !isCompleted
              ? urgentColor.withValues(alpha: 0.5)
              : Theme.of(context).dividerColor,
          width: isUrgent && !isCompleted ? 1.5 : 1,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(
              alpha: Theme.of(context).brightness == Brightness.dark
                  ? 0.10
                  : 0.03,
            ),
            blurRadius: 14,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Material(
        type: MaterialType.transparency,
        child: ListTile(
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        leading: isSkipped
            ? Padding(
                padding: const EdgeInsets.all(12),
                child: Icon(Icons.skip_next,
                    color: skippedColor.withValues(alpha: 0.7), size: 24),
              )
            : task.isReminderOnly
                ? _reminderIcon(accentColor)
                : Checkbox(
                    value: isCompleted,
                    onChanged: (_) {
                      HapticFeedback.mediumImpact();
                      ref.read(tasksProvider.notifier).toggleComplete(task.id);
                      ref.read(dashboardProvider.notifier).loadDashboard();
                    },
                  ),
        title: Row(
          children: [
            Icon(_typeIcon(task.taskType), size: 14, color: accentColor.withValues(alpha: 0.8)),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                task.title,
                style: Theme.of(context).textTheme.labelLarge?.copyWith(
                  decoration: isCompleted ? TextDecoration.lineThrough : null,
                  color: isSkipped
                      ? Theme.of(context)
                          .textTheme
                          .bodySmall
                          ?.color
                      : null,
                ),
              ),
            ),
            if (isSkipped) ...[
              const SizedBox(width: 6),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: skippedColor.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(4),
                  border: Border.all(
                      color: skippedColor.withValues(alpha: 0.4)),
                ),
                child: Text(
                  task.skippedBadge,
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: skippedColor,
                        fontWeight: FontWeight.w600,
                      ),
                ),
              ),
            ],
          ],
        ),
        subtitle: _cardSubtitle(task, type, accentColor, overdueColor, daysOverdue),
        trailing: IconButton(
          icon: Icon(Icons.delete, color: Theme.of(context).colorScheme.error),
          onPressed: () {
            HapticFeedback.mediumImpact();
            _showDeleteOptions(task);
          },
        ),
        onTap: () => _showDetails(task),
        ),
      ),
    );
  }

  Widget _cardSubtitle(
    TaskItem task,
    String type,
    Color accentColor,
    Color overdueColor,
    int daysOverdue,
  ) {
    final isOverdue = type == 'overdue';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (task.description != null && task.description!.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(
              task.description!,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ),
        if (task.dueDate != null)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Row(
              children: [
                Icon(
                  Icons.calendar_today,
                  size: 12,
                  color: isOverdue
                      ? overdueColor
                      : Theme.of(context).textTheme.bodySmall?.color,
                ),
                const SizedBox(width: 4),
                Text(
                  DateFormat('d MMM yyyy').format(task.dueDate!),
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: isOverdue ? overdueColor : null,
                  ),
                ),
                if (isOverdue) ...[
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      '($daysOverdue ${daysOverdue == 1 ? 'day' : 'days'} overdue)',
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: overdueColor,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        // Sub-task progress
        if (task.subTasks.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: _subTaskProgress(task),
          ),
        // Badges row
        Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Wrap(
            spacing: 6,
            runSpacing: 4,
            children: [
              _badge(_typeIcon(task.taskType), _typeName(task.taskType), accentColor),
              if (task.isReminderOnly)
                _badge(Icons.notifications_outlined, 'Reminder',
                    Theme.of(context).colorScheme.secondary),
              if (task.isRecurring)
                _badge(Icons.repeat, 'Recurring',
                    Theme.of(context).colorScheme.tertiary),
              if (task.priority != TaskPriority.low)
                _badge(
                  _priorityIcon(task.priority),
                  _priorityName(task.priority),
                  _priorityColor(task.priority),
                ),
              if (task.reminderTimes.isNotEmpty)
                _badge(Icons.alarm, '${task.reminderTimes.length} reminder${task.reminderTimes.length > 1 ? 's' : ''}',
                    Colors.teal),
            ],
          ),
        ),
      ],
    );
  }

  Widget _subTaskProgress(TaskItem task) {
    final done = task.subTasks.where((s) => s.isCompleted).length;
    final total = task.subTasks.length;
    final progress = total == 0 ? 0.0 : done / total;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Icon(Icons.checklist, size: 12),
            const SizedBox(width: 4),
            Text(
              '$done/$total sub-tasks',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
        const SizedBox(height: 3),
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: LinearProgressIndicator(
            value: progress,
            minHeight: 4,
            backgroundColor:
                Theme.of(context).colorScheme.surfaceContainerHighest,
          ),
        ),
      ],
    );
  }

  Widget _reminderIcon(Color color) {
    return Container(
      width: 40,
      height: 40,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        shape: BoxShape.circle,
      ),
      child: Icon(Icons.notifications_active, size: 20, color: color),
    );
  }

  Widget _badge(IconData icon, String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 11, color: color),
          const SizedBox(width: 3),
          Text(
            label,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: color,
              fontWeight: FontWeight.w600,
              fontSize: 11,
            ),
          ),
        ],
      ),
    );
  }

  // ── Skip options sheet ────────────────────────────────────────────────────

  bool _isOverdueRecurring(TaskItem task) {
    final due = task.dueDate;
    if (!task.isRecurring || task.isCompleted || due == null) return false;
    final now = DateTime.now();
    return due.isBefore(DateTime(now.year, now.month, now.day));
  }

  void _showSkipOptions(TaskItem task) {
    showModalBottomSheet(
      context: context,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '"${task.title}"',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 4),
              Text(
                'What would you like to do?',
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: 16),
              // Skip option
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.orange.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(Icons.skip_next, color: Colors.orange),
                ),
                title: const Text('Skip this occurrence'),
                subtitle: Text(
                  task.isRecurring
                      ? 'Mark as skipped — next occurrence stays on schedule'
                      : 'Mark as skipped and move to completed',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                onTap: () {
                  Navigator.pop(ctx);
                  ref.read(tasksProvider.notifier).skipTask(task.id);
                  ref.read(dashboardProvider.notifier).loadDashboard();
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('"${task.title}" skipped'),
                      duration: const Duration(seconds: 2),
                    ),
                  );
                },
              ),
              if (_isOverdueRecurring(task)) ...[
                const Divider(height: 8),
                // Catch up: skip every missed occurrence at once
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Colors.deepOrange.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(Icons.fast_forward_rounded,
                        color: Colors.deepOrange),
                  ),
                  title: const Text('Catch up to today'),
                  subtitle: Text(
                    'Skip all missed occurrences — the next one is the '
                    'first from today on',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  onTap: () async {
                    Navigator.pop(ctx);
                    final skipped = await ref
                        .read(tasksProvider.notifier)
                        .catchUpToToday(task.id);
                    ref.read(dashboardProvider.notifier).loadDashboard();
                    if (!mounted || skipped == 0) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          '"${task.title}": skipped $skipped missed '
                          'occurrence${skipped == 1 ? '' : 's'}',
                        ),
                        duration: const Duration(seconds: 3),
                      ),
                    );
                  },
                ),
              ],
              const Divider(height: 8),
              // Done on a different day (e.g. a missed class made up later)
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.green.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(Icons.event_available, color: Colors.green),
                ),
                title: const Text('Done on a different day'),
                subtitle: Text(
                  task.isRecurring
                      ? 'Made it up on another day — pick that day; '
                          'the series stays on schedule'
                      : 'Pick the day you actually did it',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                onTap: () async {
                  Navigator.pop(ctx);
                  final now = DateTime.now();
                  final today = DateTime(now.year, now.month, now.day);
                  final due = task.dueDate;
                  // Allow from a year before the due date up to today.
                  final first = (due ?? today).subtract(const Duration(days: 365));
                  final initial = due != null && due.isBefore(today) ? due : today;
                  final picked = await showDatePicker(
                    context: context,
                    initialDate: initial,
                    firstDate: first,
                    lastDate: today,
                    helpText: 'Which day was it done?',
                  );
                  if (picked == null || !mounted) return;
                  await ref
                      .read(tasksProvider.notifier)
                      .completeOn(task.id, picked);
                  ref.read(dashboardProvider.notifier).loadDashboard();
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          '"${task.title}" marked done on '
                          '${DateFormat('EEE, d MMM').format(picked)}',
                        ),
                        duration: const Duration(seconds: 2),
                      ),
                    );
                  }
                },
              ),
              const Divider(height: 8),
              // Reschedule option
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Theme.of(context)
                        .colorScheme
                        .primary
                        .withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(Icons.edit_calendar,
                      color: Theme.of(context).colorScheme.primary),
                ),
                title: const Text('Move to another day'),
                subtitle: Text(
                  'Pick a new date — task stays active, series continues from there',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                onTap: () async {
                  Navigator.pop(ctx);
                  final now = DateTime.now();
                  final picked = await showDatePicker(
                    context: context,
                    initialDate: task.dueDate != null &&
                            task.dueDate!.isAfter(now)
                        ? task.dueDate!
                        : now.add(const Duration(days: 1)),
                    firstDate: now,
                    lastDate: now.add(const Duration(days: 365)),
                    helpText: 'Move task to',
                  );
                  if (picked == null || !mounted) return;
                  ref
                      .read(tasksProvider.notifier)
                      .rescheduleTask(task.id, picked);
                  ref.read(dashboardProvider.notifier).loadDashboard();
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          '"${task.title}" moved to ${DateFormat('EEE, d MMM').format(picked)}',
                        ),
                        duration: const Duration(seconds: 2),
                      ),
                    );
                  }
                },
              ),
              const SizedBox(height: 4),
            ],
          ),
        ),
      ),
    );
  }

  // ── Task details bottom sheet ─────────────────────────────────────────────

  void _showDetails(TaskItem task) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (_) => DraggableScrollableSheet(
        initialChildSize: 0.65,
        minChildSize: 0.4,
        maxChildSize: 0.95,
        expand: false,
        builder: (ctx, sc) => SingleChildScrollView(
          controller: sc,
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Theme.of(context)
                          .colorScheme
                          .primaryContainer
                          .withValues(alpha: 0.5),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Icon(
                      _typeIcon(task.taskType),
                      size: 20,
                      color: Theme.of(context).colorScheme.primary,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      task.title,
                      style: Theme.of(context)
                          .textTheme
                          .headlineSmall
                          ?.copyWith(fontWeight: FontWeight.w700),
                    ),
                  ),
                ],
              ),

              // Badges
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  _badge(
                    _typeIcon(task.taskType),
                    _typeName(task.taskType),
                    Theme.of(context).colorScheme.primary,
                  ),
                  _badge(
                    _priorityIcon(task.priority),
                    _priorityName(task.priority),
                    _priorityColor(task.priority),
                  ),
                  if (task.isReminderOnly)
                    _badge(Icons.notifications_active, 'Reminder Only',
                        Theme.of(context).colorScheme.secondary),
                  if (task.isRecurring)
                    _badge(Icons.repeat, 'Recurring',
                        Theme.of(context).colorScheme.tertiary),
                  if (task.isSkipped)
                    _badge(Icons.skip_next, task.skippedBadge, Colors.orange),
                ],
              ),

              if (task.description != null && task.description!.isNotEmpty) ...[
                const SizedBox(height: 16),
                Text(task.description!,
                    style: Theme.of(context).textTheme.bodyLarge),
              ],

              if (task.dueDate != null) ...[
                const SizedBox(height: 16),
                Row(
                  children: [
                    Icon(Icons.calendar_today,
                        size: 18,
                        color: Theme.of(context).textTheme.bodySmall?.color),
                    const SizedBox(width: 8),
                    Text(
                      'Due: ${DateFormat('EEE, d MMM yyyy').format(task.dueDate!)}',
                      style: Theme.of(context).textTheme.bodyLarge,
                    ),
                  ],
                ),
              ],

              if (task.isCompleted && task.completedAt != null) ...[
                const SizedBox(height: 8),
                Row(
                  children: [
                    Icon(task.isSkipped ? Icons.skip_next : Icons.check_circle_outline,
                        size: 18,
                        color: Theme.of(context).textTheme.bodySmall?.color),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        task.skippedRange != null
                            ? 'Skipped: ${task.skippedRange}'
                            : '${task.isSkipped ? 'Skipped' : 'Done'}: '
                                '${DateFormat('EEE, d MMM yyyy').format(task.completedAt!)}',
                        style: Theme.of(context).textTheme.bodyLarge,
                      ),
                    ),
                  ],
                ),
              ],

              // Reminder times
              if (task.reminderTimes.isNotEmpty) ...[
                const SizedBox(height: 12),
                Text('Reminders:',
                    style: Theme.of(context).textTheme.labelMedium),
                const SizedBox(height: 4),
                ...task.reminderTimes.map(
                  (dt) => Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Row(
                      children: [
                        Icon(Icons.alarm,
                            size: 14,
                            color: Theme.of(context)
                                .textTheme
                                .bodySmall
                                ?.color),
                        const SizedBox(width: 6),
                        Text(
                          DateFormat('EEE, d MMM yyyy — h:mm a').format(dt),
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                ),
              ],

              // Sub-tasks
              if (task.subTasks.isNotEmpty) ...[
                const SizedBox(height: 16),
                Text('Sub-tasks:',
                    style: Theme.of(context).textTheme.labelMedium),
                const SizedBox(height: 6),
                ...task.subTasks.map(
                  (s) => Row(
                    children: [
                      Icon(
                        s.isCompleted
                            ? Icons.check_box
                            : Icons.check_box_outline_blank,
                        size: 18,
                        color: s.isCompleted
                            ? Theme.of(context).colorScheme.primary
                            : null,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          s.title,
                          style:
                              Theme.of(context).textTheme.bodyMedium?.copyWith(
                                    decoration: s.isCompleted
                                        ? TextDecoration.lineThrough
                                        : null,
                                  ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],

              const SizedBox(height: 24),

              // Action buttons
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () {
                        Navigator.pop(context);
                        _showDeleteOptions(task);
                      },
                      icon: const Icon(Icons.delete),
                      label: const Text('Delete'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: () {
                        Navigator.pop(context);
                        _showEditOptions(task);
                      },
                      icon: const Icon(Icons.edit),
                      label: const Text('Edit'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              // Skip / reschedule options — for any active task
              if (!task.isCompleted) ...[
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: () {
                      Navigator.pop(context);
                      _showSkipOptions(task);
                    },
                    icon: const Icon(Icons.skip_next),
                    label: const Text('Skip / Reschedule'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.orange,
                      side: const BorderSide(color: Colors.orange),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
              ],
              SizedBox(
                width: double.infinity,
                child: task.isCompleted
                    ? OutlinedButton.icon(
                        onPressed: () {
                          ref
                              .read(tasksProvider.notifier)
                              .toggleComplete(task.id);
                          ref
                              .read(dashboardProvider.notifier)
                              .loadDashboard();
                          Navigator.pop(context);
                        },
                        icon: const Icon(Icons.replay),
                        label: Text(
                            task.isReminderOnly ? 'Restore' : 'Mark Incomplete'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor:
                              Theme.of(context).brightness == Brightness.dark
                                  ? LifeFlowPalette.darkWarning
                                  : LifeFlowPalette.lightWarning,
                        ),
                      )
                    : FilledButton.icon(
                        onPressed: () {
                          HapticFeedback.mediumImpact();
                          ref
                              .read(tasksProvider.notifier)
                              .toggleComplete(task.id);
                          ref
                              .read(dashboardProvider.notifier)
                              .loadDashboard();
                          Navigator.pop(context);
                        },
                        icon: const Icon(Icons.check),
                        label: Text(
                          task.isReminderOnly ? 'Dismiss Reminder' : 'Complete',
                        ),
                      ),
              ),
              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }

  // ── Delete helpers ────────────────────────────────────────────────────────

  /// Single entry-point for all deletes. Shared with the calendar view —
  /// see recurring_task_delete_sheet.dart.
  void _showDeleteOptions(TaskItem task) => showTaskDeleteOptions(context, ref, task);

  // ── Edit helpers ──────────────────────────────────────────────────────────

  /// Single entry-point for all edits. Shows a two-choice bottom sheet for
  /// recurring tasks; navigates directly to AddEditTaskScreen otherwise.
  void _showEditOptions(TaskItem task) {
    if (!task.isRecurring) {
      _openEditTask(task, updateFuture: false);
      return;
    }

    showModalBottomSheet(
      context: context,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '"${task.title}"',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 4),
              Text(
                'This is a recurring task. How would you like to apply changes?',
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: 16),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Theme.of(context)
                        .colorScheme
                        .primaryContainer
                        .withValues(alpha: 0.5),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(Icons.event,
                      color: Theme.of(context).colorScheme.primary),
                ),
                title: const Text('This occurrence only'),
                subtitle: const Text('Changes apply to this task only'),
                onTap: () {
                  Navigator.pop(ctx);
                  _openEditTask(task, updateFuture: false);
                },
              ),
              const Divider(height: 8),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Theme.of(context)
                        .colorScheme
                        .primaryContainer
                        .withValues(alpha: 0.5),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(Icons.repeat,
                      color: Theme.of(context).colorScheme.primary),
                ),
                title: const Text('This and all future occurrences'),
                subtitle: const Text(
                    'Changes apply to this task and all upcoming tasks in the series'),
                onTap: () {
                  Navigator.pop(ctx);
                  _openEditTask(task, updateFuture: true);
                },
              ),
              const SizedBox(height: 4),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _openEditTask(TaskItem task, {required bool updateFuture}) async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => AddEditTaskScreen(task: task, updateFuture: updateFuture),
      ),
    );
    if (result == true && mounted) {
      ref.read(tasksProvider.notifier).loadData();
      ref.read(dashboardProvider.notifier).loadDashboard();
    }
  }

  // ── Completed list (Bug-2: completedAt filter + 30-day default) ───────────

  Widget _buildCompletedList(TasksState state) {
    final allCompleted = state.completedTasks;
    final query = _searchController.text.toLowerCase().trim();
    final hasActiveDateFilter = _dateFilter != _DateRange.all;

    // Filter by search query and by completedAt (not dueDate)
    final filtered = allCompleted.where((t) {
      if (query.isNotEmpty) {
        final titleMatch = t.title.toLowerCase().contains(query);
        final descMatch = t.description?.toLowerCase().contains(query) ?? false;
        if (!titleMatch && !descMatch) return false;
      }
      if (hasActiveDateFilter) {
        return _inDateRange(t.completedAt);
      }
      if (!_showAllCompleted) {
        final cutoff = DateTime.now().subtract(const Duration(days: 30));
        return (t.completedAt ?? DateTime(2000)).isAfter(cutoff);
      }
      return true;
    }).toList();

    final hiddenCount = allCompleted.length - filtered.length;
    final showBanner = !hasActiveDateFilter && !_showAllCompleted && hiddenCount > 0;

    if (filtered.isEmpty && !showBanner) {
      return Center(
        child: Container(
          margin: const EdgeInsets.all(24),
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: LifeFlowScreenTheme.tasks(context).card,
            borderRadius: BorderRadius.circular(LifeFlowTheme.radius),
            border: Border.all(color: Theme.of(context).dividerColor),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.check_circle,
                  size: 52,
                  color: Theme.of(context).textTheme.bodySmall?.color),
              const SizedBox(height: 12),
              Text(
                'No completed tasks',
                style: Theme.of(context).textTheme.bodyMedium,
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      );
    }

    return Column(
      children: [
        if (showBanner)
          Container(
            color: Theme.of(context)
                .colorScheme
                .surfaceContainerHighest
                .withValues(alpha: 0.6),
            padding:
                const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Row(
              children: [
                Icon(Icons.history,
                    size: 16,
                    color: Theme.of(context).textTheme.bodySmall?.color),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Showing last 30 days · $hiddenCount older task${hiddenCount == 1 ? '' : 's'} hidden',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ),
                TextButton(
                  onPressed: () => setState(() => _showAllCompleted = true),
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  child:
                      const Text('Show all', style: TextStyle(fontSize: 12)),
                ),
              ],
            ),
          ),
        Expanded(child: _buildList(filtered, 'completed')),
      ],
    );
  }

  // ── Static helpers ────────────────────────────────────────────────────────

  IconData _emptyIcon(String type) {
    switch (type) {
      case 'today':     return Icons.today;
      case 'upcoming':  return Icons.upcoming;
      case 'overdue':   return Icons.warning;
      case 'nodate':    return Icons.event_busy;
      case 'completed': return Icons.check_circle;
      default:          return Icons.task;
    }
  }

  String _emptyMessage(String type) {
    switch (type) {
      case 'today':     return 'No tasks for today';
      case 'upcoming':  return 'No upcoming tasks';
      case 'overdue':   return 'No overdue tasks';
      case 'nodate':    return 'No tasks without due dates';
      case 'completed': return 'No completed tasks';
      default:          return 'No tasks';
    }
  }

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
