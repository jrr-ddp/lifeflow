import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:lifeflow/app/theme/lifeflow_theme.dart';
import 'package:lifeflow/core/widgets/module_header.dart';
import 'package:lifeflow/core/widgets/module_tab_bar.dart';
import 'package:lifeflow/core/widgets/sheet_actions.dart';
import 'package:lifeflow/features/tasks/add_edit_task_screen.dart';
import 'package:lifeflow/features/tasks/manage_recurring_tasks_screen.dart';
import 'package:lifeflow/features/tasks/recurring_task_delete_sheet.dart';
import 'package:lifeflow/features/tasks/task_calendar_screen.dart';
import 'package:lifeflow/features/tasks/task_templates_data.dart';

import '../../core/utils/task_skip_label.dart';
import '../../core/widgets/floating_nav_bar.dart';
import '../../core/widgets/lifeflow_fab.dart';
import '../../core/widgets/motion.dart';
import '../../core/widgets/swipeable_widgets.dart';
import '../../data/models/task_item.dart';
import '../../data/repositories/task_repository.dart';
import '../dashboard/dashboard_conroller.dart';
import '../money/widgets/money_list_parts.dart' show DetailInfoCard;
import 'tasks_controller.dart';
import 'widgets/task_parts.dart';

enum _DateRange { all, today, week, month, lastMonth, custom }

enum _TasksTab { today, upcoming, overdue, noDate, completed }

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

  void _refreshAll() {
    ref.read(tasksProvider.notifier).loadData();
    ref.read(dashboardProvider.notifier).loadDashboard();
  }

  void _toggle(TaskItem task) {
    ref.read(tasksProvider.notifier).toggleComplete(task.id);
    ref.read(dashboardProvider.notifier).loadDashboard();
  }

  // ── Build ─────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(tasksProvider);
    final colors = LifeFlowScreenTheme.tasks(context);
    final filterActive = state.filter.isActive;
    final brand = LifeFlowPalette.brandEndOf(context);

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
          color: brand,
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
        bottom: ModuleTabBar(
          controller: _tabController,
          tabs: [
            ModuleTab(
              icon: Icons.today,
              label: 'Today',
              count: state.rawTodayCount,
            ),
            ModuleTab(
              icon: Icons.upcoming,
              label: 'Upcoming',
              count: state.upcomingTasks.length,
            ),
            ModuleTab(
              icon: Icons.warning,
              label: 'Overdue',
              count: state.rawOverdueCount,
              color: taskToneColor(context, TaskTone.late),
            ),
            ModuleTab(
              icon: Icons.event_busy,
              label: 'No date',
              count: state.noDateTasks.length,
            ),
            ModuleTab(
              icon: Icons.check_circle,
              label: 'Done',
              color: taskToneColor(context, TaskTone.done),
            ),
          ],
        ),
      ),
      body: state.isLoading
          ? const Center(child: CircularProgressIndicator())
          : TabBarView(
              controller: _tabController,
              children: [
                _buildTab(
                  _TasksTab.today,
                  _filterTasks(state.todayTasks),
                  state,
                ),
                _buildTab(
                  _TasksTab.upcoming,
                  _filterTasks(state.upcomingTasks),
                  state,
                ),
                _buildTab(
                  _TasksTab.overdue,
                  _filterTasks(state.overdueTasks),
                  state,
                ),
                _buildTab(
                  _TasksTab.noDate,
                  _filterTasks(state.noDateTasks),
                  state,
                ),
                _buildCompletedTab(state),
              ],
            ),
      floatingActionButtonLocation: NavBarInset.fabLocation(context),
      floatingActionButton: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          LifeFlowFab(
            key: const ValueKey('template_fab'),
            small: true,
            icon: Icons.view_list_outlined,
            tooltip: 'Use template',
            onPressed: () => _showTemplatesSheet(context),
          ),
          const SizedBox(height: 12),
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

  // ── Date filter ───────────────────────────────────────────────────────────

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
    if (_dateFilter == _DateRange.custom) {
      final r = _customDateRange;
      if (r == null) return 'Custom';
      final f = DateFormat('d MMM y');
      return '${f.format(r.start)} – ${f.format(r.end)}';
    }
    return _labelForDateRange(_dateFilter);
  }

  String _labelForDateRange(_DateRange r) {
    switch (r) {
      case _DateRange.all:
        return 'All time';
      case _DateRange.today:
        return 'Today';
      case _DateRange.week:
        return 'This week';
      case _DateRange.month:
        return 'This month';
      case _DateRange.lastMonth:
        return 'Last month';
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
      if (mounted) _refreshAll();
    }
  }

  void _showDateFilterSheet(BuildContext context) {
    final brand = LifeFlowPalette.brandEndOf(context);
    showModalBottomSheet(
      context: context,
      showDragHandle: true,
      backgroundColor: LifeFlowScreenTheme.tasks(context).card,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Show tasks due in',
                style: Theme.of(
                  context,
                ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 4),
              Text(
                'Done tasks use the day they were completed.',
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: 14),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final r in _DateRange.values.where(
                    (r) => r != _DateRange.custom,
                  ))
                    ChoiceChip(
                      label: Text(_labelForDateRange(r)),
                      selected: _dateFilter == r,
                      showCheckmark: false,
                      selectedColor: brand.withValues(alpha: 0.16),
                      labelStyle: TextStyle(
                        fontWeight: _dateFilter == r
                            ? FontWeight.w800
                            : FontWeight.w500,
                        color: _dateFilter == r ? brand : null,
                      ),
                      onSelected: (_) {
                        HapticFeedback.selectionClick();
                        setState(() {
                          _dateFilter = r;
                          _showAllCompleted = false;
                        });
                        Navigator.pop(ctx);
                      },
                    ),
                ],
              ),
              const SizedBox(height: 14),
              OutlinedButton.icon(
                icon: const Icon(Icons.edit_calendar_rounded, size: 18),
                label: const Text('Pick dates…'),
                onPressed: () async {
                  Navigator.pop(ctx);
                  final range = await showDateRangePicker(
                    context: context,
                    firstDate: DateTime(2020),
                    lastDate: DateTime(2035),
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
            ],
          ),
        ),
      ),
    );
  }

  /// A thin rounded strip under the hero (date range, filters, older done
  /// tasks hidden) with an action on the right.
  Widget _infoStrip({
    required IconData icon,
    required String text,
    required String action,
    required VoidCallback onAction,
    Color? color,
  }) {
    final c = color ?? LifeFlowPalette.brandEndOf(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
      child: Container(
        padding: const EdgeInsets.fromLTRB(12, 4, 4, 4),
        decoration: BoxDecoration(
          color: c.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: c.withValues(alpha: 0.25)),
        ),
        child: Row(
          children: [
            Icon(icon, size: 16, color: c),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                text,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: c,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            TextButton(
              onPressed: onAction,
              style: TextButton.styleFrom(
                visualDensity: VisualDensity.compact,
                padding: const EdgeInsets.symmetric(horizontal: 8),
              ),
              child: Text(action),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSearchBar() {
    final colors = LifeFlowScreenTheme.tasks(context);
    return AnimatedSize(
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeInOut,
      alignment: Alignment.topCenter,
      child: _searchActive
          ? Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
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
                  fillColor: colors.card,
                  contentPadding: const EdgeInsets.symmetric(vertical: 8),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(
                      color: Theme.of(context).dividerColor,
                    ),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(
                      color: Theme.of(context).dividerColor,
                    ),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(
                      color: Theme.of(context).colorScheme.primary,
                    ),
                  ),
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

  String _filterDescription(TaskFilterState f) {
    final parts = <String>[];
    if (f.remindersOnly) parts.add('Reminders only');
    if (f.selectedTypes.isNotEmpty) {
      parts.add(f.selectedTypes.map(taskTypeName).join(', '));
    }
    if (f.selectedPriorities.isNotEmpty) {
      parts.add(f.selectedPriorities.map(taskPriorityName).join(', '));
    }
    return 'Filters: ${parts.join(' • ')}';
  }

  // ── Filter pop-up ─────────────────────────────────────────────────────────

  void _showFilterSheet(BuildContext ctx, TasksState state) {
    var filter = state.filter;
    final brand = LifeFlowPalette.brandEndOf(ctx);

    Widget sectionTitle(BuildContext c, String text) => Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        text.toUpperCase(),
        style: Theme.of(c).textTheme.bodySmall?.copyWith(
          fontWeight: FontWeight.w800,
          letterSpacing: 0.8,
          fontSize: 11,
        ),
      ),
    );

    showModalBottomSheet(
      context: ctx,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: LifeFlowScreenTheme.tasks(ctx).card,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => StatefulBuilder(
        builder: (ctx2, setModal) => DraggableScrollableSheet(
          initialChildSize: 0.66,
          minChildSize: 0.4,
          maxChildSize: 0.92,
          expand: false,
          builder: (_, sc) => Column(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  controller: sc,
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              'Filter tasks',
                              style: Theme.of(ctx2).textTheme.titleMedium
                                  ?.copyWith(fontWeight: FontWeight.w800),
                            ),
                          ),
                          TextButton(
                            onPressed: () {
                              setModal(() => filter = TaskFilterState.empty);
                            },
                            child: const Text('Reset'),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Container(
                        decoration: BoxDecoration(
                          color: brand.withValues(alpha: 0.06),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: SwitchListTile(
                          secondary: Icon(
                            Icons.notifications_active_rounded,
                            color: brand,
                          ),
                          title: const Text('Reminders only'),
                          value: filter.remindersOnly,
                          onChanged: (v) => setModal(
                            () => filter = filter.copyWith(remindersOnly: v),
                          ),
                        ),
                      ),
                      const SizedBox(height: 18),
                      sectionTitle(ctx2, 'Task type'),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: TaskType.values.map((t) {
                          final sel = filter.selectedTypes.contains(t);
                          final c = taskTypeColor(t);
                          return FilterChip(
                            avatar: Icon(taskTypeIcon(t), size: 15, color: c),
                            label: Text(taskTypeName(t)),
                            selected: sel,
                            showCheckmark: false,
                            selectedColor: c.withValues(alpha: 0.18),
                            side: BorderSide(
                              color: sel
                                  ? c.withValues(alpha: 0.5)
                                  : Theme.of(ctx2).dividerColor,
                            ),
                            labelStyle: TextStyle(
                              fontSize: 12.5,
                              fontWeight: sel
                                  ? FontWeight.w800
                                  : FontWeight.w500,
                              color: sel ? c : null,
                            ),
                            onSelected: (v) {
                              final next = Set<TaskType>.from(
                                filter.selectedTypes,
                              );
                              v ? next.add(t) : next.remove(t);
                              setModal(
                                () => filter = filter.copyWith(
                                  selectedTypes: next,
                                ),
                              );
                            },
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 18),
                      sectionTitle(ctx2, 'Priority'),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: TaskPriority.values.map((p) {
                          final sel = filter.selectedPriorities.contains(p);
                          final c = taskPriorityColor(p);
                          return FilterChip(
                            avatar: Icon(
                              Icons.flag_rounded,
                              size: 15,
                              color: c,
                            ),
                            label: Text(taskPriorityName(p)),
                            selected: sel,
                            showCheckmark: false,
                            selectedColor: c.withValues(alpha: 0.18),
                            side: BorderSide(
                              color: sel
                                  ? c.withValues(alpha: 0.5)
                                  : Theme.of(ctx2).dividerColor,
                            ),
                            labelStyle: TextStyle(
                              fontSize: 12.5,
                              fontWeight: sel
                                  ? FontWeight.w800
                                  : FontWeight.w500,
                              color: sel ? c : null,
                            ),
                            onSelected: (v) {
                              final next = Set<TaskPriority>.from(
                                filter.selectedPriorities,
                              );
                              v ? next.add(p) : next.remove(p);
                              setModal(
                                () => filter = filter.copyWith(
                                  selectedPriorities: next,
                                ),
                              );
                            },
                          );
                        }).toList(),
                      ),
                    ],
                  ),
                ),
              ),
              SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
                  child: SheetActionBar(
                    actions: [
                      SheetAction(
                        label: 'Apply filters',
                        icon: Icons.tune_rounded,
                        primary: true,
                        onTap: () {
                          ref.read(tasksProvider.notifier).updateFilter(filter);
                          Navigator.pop(ctx2);
                        },
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ── Templates pop-up ──────────────────────────────────────────────────────

  void _showTemplatesSheet(BuildContext ctx) {
    showModalBottomSheet(
      context: ctx,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: LifeFlowScreenTheme.tasks(ctx).card,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => DraggableScrollableSheet(
        initialChildSize: 0.66,
        minChildSize: 0.4,
        maxChildSize: 0.92,
        expand: false,
        builder: (ctx2, sc) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Task templates',
                    style: Theme.of(ctx2).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Ready-made lists — one tap adds every task.',
                    style: Theme.of(ctx2).textTheme.bodySmall,
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView.builder(
                controller: sc,
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                itemCount: TaskTemplatesData.templates.length,
                itemBuilder: (_, i) {
                  final tmpl = TaskTemplatesData.templates[i];
                  return EntranceMotion(
                    index: i.clamp(0, 6),
                    style: EntranceStyle.soft,
                    child: SheetChoiceTile(
                      icon: tmpl.icon,
                      color: tmpl.color,
                      title: '${tmpl.name} · ${tmpl.items.length} tasks',
                      subtitle: tmpl.description,
                      onTap: () {
                        Navigator.pop(ctx2);
                        _applyTemplate(tmpl);
                      },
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
    _refreshAll();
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

  Future<void> _openAddTask(BuildContext ctx) async {
    final result = await Navigator.push(
      ctx,
      MaterialPageRoute(builder: (_) => const AddEditTaskScreen()),
    );
    if (result == true) _refreshAll();
  }

  // ── Tabs ──────────────────────────────────────────────────────────────────

  Widget _buildTab(
    _TasksTab tab,
    List<TaskItem> tasks,
    TasksState state, {
    Widget? extraHeader,
  }) {
    final colors = LifeFlowScreenTheme.tasks(context);
    final now = DateTime.now();
    final query = _searchController.text.trim();

    final groups = switch (tab) {
      _TasksTab.today => groupTodayTasks(tasks),
      _TasksTab.upcoming => groupUpcomingTasks(tasks, now),
      _TasksTab.overdue => groupOverdueTasks(tasks, now),
      _TasksTab.noDate =>
        tasks.isEmpty
            ? <(String, List<TaskItem>)>[]
            : [('Whenever you can', tasks)],
      _TasksTab.completed => groupCompletedTasks(tasks, now),
    };

    final header = <Widget>[
      if (query.isEmpty)
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
          child: EntranceMotion(
            style: EntranceStyle.flip,
            child: _buildHero(tab, tasks, state, now),
          ),
        ),
      _buildSearchBar(),
      if (state.filter.isActive)
        _infoStrip(
          icon: Icons.tune_rounded,
          text: _filterDescription(state.filter),
          action: 'Clear',
          onAction: () => ref.read(tasksProvider.notifier).clearFilter(),
        ),
      if (_dateFilter != _DateRange.all)
        _infoStrip(
          icon: Icons.date_range_rounded,
          text: 'Showing: $_dateFilterLabel',
          action: 'Clear',
          onAction: () => setState(() {
            _dateFilter = _DateRange.all;
            _customDateRange = null;
            _showAllCompleted = false;
          }),
        ),
      ?extraHeader,
      const SizedBox(height: 10),
    ];

    return RefreshIndicator(
      onRefresh: () => ref.read(tasksProvider.notifier).loadData(),
      child: CustomScrollView(
        key: PageStorageKey<String>('tasks_${tab.name}'),
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          SliverList(delegate: SliverChildListDelegate(header)),
          if (tasks.isEmpty)
            SliverFillRemaining(
              hasScrollBody: false,
              child: Center(child: _buildEmpty(tab, query)),
            )
          else
            SliverPadding(
              padding: EdgeInsets.fromLTRB(
                16,
                0,
                16,
                24 + navListBottomSpace(context),
              ),
              sliver: SliverList.builder(
                itemCount: groups.length,
                itemBuilder: (context, index) {
                  final (title, list) = groups[index];
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: EntranceMotion(
                      index: index.clamp(0, 4),
                      child: TaskGroupCard(
                        title: title,
                        tasks: list,
                        colors: colors,
                        titleColor: tab == _TasksTab.overdue
                            ? taskToneColor(context, TaskTone.late)
                            : null,
                        rowBuilder: (t) => SwipeableListItem(
                          itemName: t.title,
                          onDelete: () {
                            HapticFeedback.mediumImpact();
                            _showDeleteOptions(t);
                          },
                          onSkip: t.isCompleted
                              ? null
                              : () {
                                  HapticFeedback.mediumImpact();
                                  _showSkipOptions(t);
                                },
                          child: TaskRow(
                            task: t,
                            now: now,
                            background: colors.card,
                            onTap: () => _showDetails(t),
                            onLongPress: () {
                              HapticFeedback.mediumImpact();
                              _showEditOptions(t);
                            },
                            onToggle: () => _toggle(t),
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildHero(
    _TasksTab tab,
    List<TaskItem> tasks,
    TasksState state,
    DateTime now,
  ) {
    final colors = LifeFlowScreenTheme.tasks(context);
    final brand = LifeFlowPalette.brandEndOf(context);
    final today = DateTime(now.year, now.month, now.day);
    bool doneOn(TaskItem t, DateTime from) =>
        t.isCompleted &&
        !t.isSkipped &&
        t.completedAt != null &&
        !t.completedAt!.isBefore(from);

    switch (tab) {
      case _TasksTab.today:
        final doneToday = state.tasks.where((t) => doneOn(t, today)).length;
        final left = tasks.where((t) => !t.isReminderOnly).length;
        final total = doneToday + left;
        final next = tasks
            .where((t) => !t.isReminderOnly)
            .where((t) => t.dueDate != null && taskHasTime(t.dueDate!))
            .where((t) => t.dueDate!.isAfter(now))
            .firstOrNull;
        return TasksHero(
          label: DateFormat('EEEE, d MMMM').format(now),
          title: total == 0
              ? 'A free day'
              : left == 0
              ? 'All done for today'
              : '$doneToday of $total done',
          subtitle: next != null
              ? 'Next: ${next.title} · ${DateFormat('h:mm a').format(next.dueDate!)}'
              : left > 0
              ? '$left still to do'
              : (total > 0 ? 'Great work — enjoy the rest of the day' : null),
          tone: left == 0 && total > 0
              ? taskToneColor(context, TaskTone.done)
              : brand,
          progress: total == 0 ? 0 : doneToday / total,
          bigText: total == 0 ? '0' : '${(doneToday * 100 / total).round()}%',
          colors: colors,
        );
      case _TasksTab.upcoming:
        final in7 = tasks
            .where(
              (t) =>
                  t.dueDate != null &&
                  t.dueDate!.isBefore(today.add(const Duration(days: 8))),
            )
            .length;
        return TasksHero(
          label: 'Coming up',
          title: '$in7 in the next 7 days',
          subtitle: tasks.length > in7
              ? '${tasks.length - in7} more later'
              : null,
          tone: brand,
          bigText: '${tasks.length}',
          colors: colors,
          bottom: TaskWeekStrip(tasks: tasks, now: now, tone: brand),
        );
      case _TasksTab.overdue:
        final late = taskToneColor(context, TaskTone.late);
        final oldest = tasks.isEmpty
            ? null
            : tasks
                  .map((t) => t.dueDate!)
                  .reduce((a, b) => a.isBefore(b) ? a : b);
        final days = oldest == null
            ? 0
            : today
                  .difference(DateTime(oldest.year, oldest.month, oldest.day))
                  .inDays;
        return TasksHero(
          label: 'Overdue',
          title: tasks.isEmpty
              ? 'Nothing overdue'
              : '${tasks.length} ${tasks.length == 1 ? 'task' : 'tasks'} waiting',
          subtitle: tasks.isEmpty
              ? null
              : 'Oldest $days ${days == 1 ? 'day' : 'days'} late · '
                    'swipe right to skip or move',
          tone: tasks.isEmpty ? taskToneColor(context, TaskTone.done) : late,
          bigText: '${tasks.length}',
          colors: colors,
        );
      case _TasksTab.noDate:
        return TasksHero(
          label: 'No date',
          title:
              '${tasks.length} ${tasks.length == 1 ? 'task' : 'tasks'} for someday',
          subtitle: 'Give them a day so LifeFlow can remind you',
          tone: const Color(0xFF64748B),
          bigText: '${tasks.length}',
          colors: colors,
        );
      case _TasksTab.completed:
        final week = state.tasks
            .where((t) => doneOn(t, today.subtract(const Duration(days: 6))))
            .length;
        final streak = taskDoneStreak(state.tasks, now);
        return TasksHero(
          label: 'Last 7 days',
          title: '$week ${week == 1 ? 'task' : 'tasks'} done',
          subtitle: streak > 1
              ? '$streak-day streak — keep it going!'
              : 'Tick a task every day to build a streak',
          tone: taskToneColor(context, TaskTone.done),
          bigText: '$week',
          colors: colors,
        );
    }
  }

  Widget _buildEmpty(_TasksTab tab, String query) {
    final brand = LifeFlowPalette.brandEndOf(context);
    if (query.isNotEmpty) {
      return TasksEmptyState(
        icon: Icons.search_off_rounded,
        tone: brand,
        title: 'No results for "$query"',
        message: 'Try another word from the title or notes.',
      );
    }
    switch (tab) {
      case _TasksTab.today:
        return TasksEmptyState(
          icon: Icons.wb_sunny_outlined,
          tone: brand,
          title: 'No tasks for today',
          message: 'Plan something, or enjoy a free day.',
          onAction: () => _openAddTask(context),
        );
      case _TasksTab.upcoming:
        return TasksEmptyState(
          icon: Icons.event_note_outlined,
          tone: brand,
          title: 'No upcoming tasks',
          message: 'Add tasks with a date to see them here.',
          onAction: () => _openAddTask(context),
        );
      case _TasksTab.overdue:
        return TasksEmptyState(
          icon: Icons.verified_rounded,
          tone: taskToneColor(context, TaskTone.done),
          title: 'No overdue tasks',
          message: 'You are all caught up. Nice work!',
        );
      case _TasksTab.noDate:
        return TasksEmptyState(
          icon: Icons.inbox_outlined,
          tone: const Color(0xFF64748B),
          title: 'No tasks without due dates',
          message: 'Ideas and someday tasks without a date land here.',
        );
      case _TasksTab.completed:
        return TasksEmptyState(
          icon: Icons.task_alt_rounded,
          tone: taskToneColor(context, TaskTone.done),
          title: 'No completed tasks',
          message: 'Tick a task to see it here.',
        );
    }
  }

  // ── Completed tab (completedAt filter + 30-day default) ───────────────────

  Widget _buildCompletedTab(TasksState state) {
    final allCompleted = state.completedTasks;
    final query = _searchController.text.toLowerCase().trim();
    final hasActiveDateFilter = _dateFilter != _DateRange.all;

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
    final showBanner =
        !hasActiveDateFilter && !_showAllCompleted && hiddenCount > 0;

    return _buildTab(
      _TasksTab.completed,
      filtered,
      state,
      extraHeader: showBanner
          ? _infoStrip(
              icon: Icons.history_rounded,
              color: Theme.of(context).textTheme.bodySmall?.color,
              text:
                  'Showing last 30 days · $hiddenCount older '
                  'task${hiddenCount == 1 ? '' : 's'} hidden',
              action: 'Show all',
              onAction: () => setState(() => _showAllCompleted = true),
            )
          : null,
    );
  }

  // ── Skip options pop-up ───────────────────────────────────────────────────

  bool _isOverdueRecurring(TaskItem task) {
    final due = task.dueDate;
    if (!task.isRecurring || task.isCompleted || due == null) return false;
    final now = DateTime.now();
    return due.isBefore(DateTime(now.year, now.month, now.day));
  }

  /// Title + explanation at the top of a choice pop-up.
  Widget _choiceHeader(String title, String subtitle) => Padding(
    padding: const EdgeInsets.only(bottom: 14),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: Theme.of(
            context,
          ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 2),
        Text(subtitle, style: Theme.of(context).textTheme.bodySmall),
      ],
    ),
  );

  Future<void> _showChoiceSheet(List<Widget> Function(BuildContext) build) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: LifeFlowScreenTheme.tasks(context).card,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final (i, w) in build(ctx).indexed)
                EntranceMotion(
                  index: i.clamp(0, 5),
                  style: EntranceStyle.soft,
                  child: w,
                ),
            ],
          ),
        ),
      ),
    );
  }

  void _showSkipOptions(TaskItem task) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final amber = isDark
        ? LifeFlowPalette.darkWarning
        : LifeFlowPalette.lightWarning;
    final green = taskToneColor(context, TaskTone.done);
    final brand = LifeFlowPalette.brandEndOf(context);

    _showChoiceSheet(
      (ctx) => [
        _choiceHeader('"${task.title}"', 'What would you like to do?'),
        SheetChoiceTile(
          icon: Icons.skip_next_rounded,
          color: amber,
          title: 'Skip this occurrence',
          subtitle: task.isRecurring
              ? 'Mark as skipped — next occurrence stays on schedule'
              : 'Mark as skipped and move to completed',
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
        if (_isOverdueRecurring(task))
          SheetChoiceTile(
            icon: Icons.fast_forward_rounded,
            color: Colors.deepOrange,
            title: 'Catch up to today',
            subtitle:
                'Skip all missed occurrences — the next one is the '
                'first from today on',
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
        SheetChoiceTile(
          icon: Icons.event_available_rounded,
          color: green,
          title: 'Done on a different day',
          subtitle: task.isRecurring
              ? 'Made it up on another day — pick that day; '
                    'the series stays on schedule'
              : 'Pick the day you actually did it',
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
            await ref.read(tasksProvider.notifier).completeOn(task.id, picked);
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
        SheetChoiceTile(
          icon: Icons.edit_calendar_rounded,
          color: brand,
          title: 'Move to another day',
          subtitle:
              'Pick a new date — task stays active, series continues '
              'from there',
          onTap: () async {
            Navigator.pop(ctx);
            final now = DateTime.now();
            final picked = await showDatePicker(
              context: context,
              initialDate: task.dueDate != null && task.dueDate!.isAfter(now)
                  ? task.dueDate!
                  : now.add(const Duration(days: 1)),
              firstDate: now,
              lastDate: now.add(const Duration(days: 365)),
              helpText: 'Move task to',
            );
            if (picked == null || !mounted) return;
            ref.read(tasksProvider.notifier).rescheduleTask(task.id, picked);
            ref.read(dashboardProvider.notifier).loadDashboard();
            if (mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    '"${task.title}" moved to '
                    '${DateFormat('EEE, d MMM').format(picked)}',
                  ),
                  duration: const Duration(seconds: 2),
                ),
              );
            }
          },
        ),
      ],
    );
  }

  // ── Task details pop-up ───────────────────────────────────────────────────

  void _showDetails(TaskItem original) {
    String full(DateTime d) => taskHasTime(d)
        ? DateFormat('EEE, d MMM y · h:mm a').format(d)
        : DateFormat('EEE, d MMM y').format(d);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: LifeFlowScreenTheme.tasks(context).card,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => DraggableScrollableSheet(
        initialChildSize: 0.68,
        minChildSize: 0.35,
        maxChildSize: 0.95,
        expand: false,
        // Watches the list so sub-task ticks show at once.
        builder: (sheetContext, sc) => Consumer(
          builder: (context, ref, _) {
            final task =
                ref
                    .watch(tasksProvider)
                    .tasks
                    .where((t) => t.id == original.id)
                    .firstOrNull ??
                original;
            final theme = Theme.of(context);
            final typeColor = taskTypeColor(task.taskType);
            final subDone = task.subTasks.where((s) => s.isCompleted).length;

            return Column(
              children: [
                Expanded(
                  child: SingleChildScrollView(
                    controller: sc,
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        EntranceMotion(
                          style: EntranceStyle.pop,
                          child: TaskDetailHero(
                            task: task,
                            now: DateTime.now(),
                          ),
                        ),
                        if (task.description != null &&
                            task.description!.trim().isNotEmpty) ...[
                          const SizedBox(height: 16),
                          Container(
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: typeColor.withValues(alpha: 0.06),
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color: typeColor.withValues(alpha: 0.18),
                              ),
                            ),
                            child: Text(
                              task.description!,
                              style: theme.textTheme.bodyMedium,
                            ),
                          ),
                        ],
                        if (task.subTasks.isNotEmpty) ...[
                          const SizedBox(height: 12),
                          Container(
                            decoration: BoxDecoration(
                              color: theme.colorScheme.onSurface.withValues(
                                alpha: 0.03,
                              ),
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(color: theme.dividerColor),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Padding(
                                  padding: const EdgeInsets.fromLTRB(
                                    14,
                                    12,
                                    14,
                                    4,
                                  ),
                                  child: Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          'Sub-tasks',
                                          style: theme.textTheme.labelLarge
                                              ?.copyWith(
                                                fontWeight: FontWeight.w800,
                                              ),
                                        ),
                                      ),
                                      Text(
                                        '$subDone/${task.subTasks.length}',
                                        style: theme.textTheme.bodySmall
                                            ?.copyWith(
                                              fontWeight: FontWeight.w800,
                                            ),
                                      ),
                                    ],
                                  ),
                                ),
                                for (final s in task.subTasks)
                                  CheckboxListTile(
                                    dense: true,
                                    value: s.isCompleted,
                                    controlAffinity:
                                        ListTileControlAffinity.leading,
                                    activeColor: typeColor,
                                    title: Text(
                                      s.title,
                                      style: TextStyle(
                                        decoration: s.isCompleted
                                            ? TextDecoration.lineThrough
                                            : null,
                                      ),
                                    ),
                                    onChanged: (_) {
                                      HapticFeedback.selectionClick();
                                      ref
                                          .read(tasksProvider.notifier)
                                          .toggleSubTask(task.id, s.uid);
                                    },
                                  ),
                                const SizedBox(height: 4),
                              ],
                            ),
                          ),
                        ],
                        const SizedBox(height: 12),
                        DetailInfoCard(
                          rows: [
                            if (task.dueDate != null)
                              (Icons.event_rounded, 'Due', full(task.dueDate!)),
                            if (task.isRecurring)
                              (
                                Icons.autorenew_rounded,
                                'Repeats',
                                task.isSeriesPaused
                                    ? '${taskRepeatName(task)} (paused)'
                                    : taskRepeatName(task),
                              ),
                            (
                              Icons.flag_rounded,
                              'Priority',
                              taskPriorityName(task.priority),
                            ),
                            if (task.isCompleted && task.completedAt != null)
                              (
                                task.isSkipped
                                    ? Icons.skip_next_rounded
                                    : Icons.task_alt_rounded,
                                task.isSkipped ? 'Skipped' : 'Done',
                                task.skippedRange ??
                                    DateFormat(
                                      'EEE, d MMM y',
                                    ).format(task.completedAt!),
                              ),
                            for (final r in task.reminderTimes)
                              (
                                Icons.alarm_rounded,
                                'Reminder',
                                DateFormat('EEE, d MMM · h:mm a').format(r),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                SafeArea(
                  top: false,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
                    child: SheetActionBar(
                      actions: [
                        SheetAction(
                          label: 'Delete',
                          icon: Icons.delete_outline_rounded,
                          destructive: true,
                          onTap: () {
                            Navigator.pop(sheetContext);
                            _showDeleteOptions(task);
                          },
                        ),
                        SheetAction(
                          label: 'Edit',
                          icon: Icons.edit_rounded,
                          onTap: () {
                            Navigator.pop(sheetContext);
                            _showEditOptions(task);
                          },
                        ),
                        if (!task.isCompleted)
                          SheetAction(
                            label: 'Skip',
                            icon: Icons.skip_next_rounded,
                            onTap: () {
                              Navigator.pop(sheetContext);
                              _showSkipOptions(task);
                            },
                          ),
                        if (task.isCompleted)
                          SheetAction(
                            label: task.isReminderOnly
                                ? 'Restore'
                                : 'Undo done',
                            icon: Icons.replay_rounded,
                            onTap: () {
                              _toggle(task);
                              Navigator.pop(sheetContext);
                            },
                          )
                        else
                          SheetAction(
                            label: task.isReminderOnly
                                ? 'Dismiss reminder'
                                : 'Mark complete',
                            icon: Icons.check_rounded,
                            primary: true,
                            onTap: () {
                              _toggle(task);
                              Navigator.pop(sheetContext);
                            },
                          ),
                      ],
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  // ── Delete / edit helpers ─────────────────────────────────────────────────

  /// Single entry-point for all deletes. Shared with the calendar view —
  /// see recurring_task_delete_sheet.dart.
  void _showDeleteOptions(TaskItem task) =>
      showTaskDeleteOptions(context, ref, task);

  /// Single entry-point for all edits. Asks "this one or all future" for
  /// recurring tasks; opens the form directly otherwise.
  void _showEditOptions(TaskItem task) {
    if (!task.isRecurring) {
      _openEditTask(task, updateFuture: false);
      return;
    }
    final brand = LifeFlowPalette.brandEndOf(context);
    _showChoiceSheet(
      (ctx) => [
        _choiceHeader(
          '"${task.title}"',
          'This is a recurring task. How would you like to apply changes?',
        ),
        SheetChoiceTile(
          icon: Icons.event_rounded,
          color: brand,
          title: 'This occurrence only',
          subtitle: 'Changes apply to this task only',
          onTap: () {
            Navigator.pop(ctx);
            _openEditTask(task, updateFuture: false);
          },
        ),
        SheetChoiceTile(
          icon: Icons.repeat_rounded,
          color: const Color(0xFF8B5CF6),
          title: 'This and all future occurrences',
          subtitle:
              'Changes apply to this task and all upcoming tasks in the '
              'series',
          onTap: () {
            Navigator.pop(ctx);
            _openEditTask(task, updateFuture: true);
          },
        ),
      ],
    );
  }

  Future<void> _openEditTask(
    TaskItem task, {
    required bool updateFuture,
  }) async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) =>
            AddEditTaskScreen(task: task, updateFuture: updateFuture),
      ),
    );
    if (result == true && mounted) _refreshAll();
  }
}
