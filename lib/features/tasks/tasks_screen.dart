import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lifeflow/features/tasks/add_edit_task_screen.dart';
import 'tasks_controller.dart';
import '../../data/models/task_item.dart';
import '../dashboard/dashboard_conroller.dart';
import '../../core/widgets/swipeable_widgets.dart';
import 'package:flutter/services.dart';
import 'package:lifeflow/app/theme/lifeflow_theme.dart';

class TasksScreen extends ConsumerStatefulWidget {
  const TasksScreen({super.key});

  @override
  ConsumerState<TasksScreen> createState() => _TasksScreenState();
}

class _TasksScreenState extends ConsumerState<TasksScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 5, vsync: this);

    Future.microtask(() {
      ref.read(tasksProvider.notifier).loadData();
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(tasksProvider);
    final colors = LifeFlowScreenTheme.tasks(context);

    return Scaffold(
      backgroundColor: colors.body,
      appBar: AppBar(
        backgroundColor: colors.header,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        title: const Text('Tasks'),
        bottom: TabBar(
          controller: _tabController,
          isScrollable: false,
          tabAlignment: TabAlignment.fill,
          dividerColor: Colors.transparent,
          labelColor: Theme.of(context).colorScheme.primary,
          unselectedLabelColor: Theme.of(context).textTheme.bodySmall?.color,
          indicatorColor: Theme.of(context).colorScheme.primary,
          tabs: [
            Tab(
              icon: state.todayTasks.isNotEmpty
                  ? Badge(
                      label: Text('${state.todayTasks.length}'),
                      child: const Icon(Icons.today),
                    )
                  : const Icon(Icons.today),
            ),
            Tab(
              icon: state.upcomingTasks.isNotEmpty
                  ? Badge(
                      label: Text('${state.upcomingTasks.length}'),
                      child: const Icon(Icons.upcoming),
                    )
                  : const Icon(Icons.upcoming),
            ),
            Tab(
              icon: state.overdueTasks.isNotEmpty
                  ? Badge(
                      label: Text('${state.overdueTasks.length}'),
                      backgroundColor: Theme.of(context).colorScheme.error,
                      child: const Icon(Icons.warning),
                    )
                  : const Icon(Icons.warning),
            ),
            Tab(
              icon: state.noDateTasks.isNotEmpty
                  ? Badge(
                      label: Text('${state.noDateTasks.length}'),
                      child: const Icon(Icons.event_busy),
                    )
                  : const Icon(Icons.event_busy),
            ),
            Tab(
              icon: state.completedTasks.isNotEmpty
                  ? Badge(
                      label: Text('${state.completedTasks.length}'),
                      child: const Icon(Icons.check_circle),
                    )
                  : const Icon(Icons.check_circle),
            ),
          ],
        ),
      ),

      body: state.isLoading
          ? const Center(child: CircularProgressIndicator())
          : TabBarView(
              // ✅ Changed from TabBar to TabBarView
              controller: _tabController,
              children: [
                _buildTasksList(state.todayTasks, 'today'),
                _buildTasksList(state.upcomingTasks, 'upcoming'),
                _buildTasksList(state.overdueTasks, 'overdue'),
                _buildTasksList(state.noDateTasks, 'nodate'),
                _buildTasksList(state.completedTasks, 'completed'),
              ],
            ),
      floatingActionButton: FloatingActionButton(
        onPressed: () async {
          final result = await Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => const AddEditTaskScreen()),
          );

          if (result == true) {
            ref.read(tasksProvider.notifier).loadData();
            ref.read(dashboardProvider.notifier).loadDashboard();
          }
        },
        child: const Icon(Icons.add),
      ),
    );
  }

  Widget _buildTasksList(List<TaskItem> tasks, String type) {
    if (tasks.isEmpty) {
      return Center(
        child: Container(
          margin: const EdgeInsets.all(24),
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: LifeFlowScreenTheme.tasks(context).card,
            borderRadius: BorderRadius.circular(LifeFlowTheme.radius),
            border: Border.all(color: Theme.of(context).dividerColor, width: 1),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                _getEmptyIcon(type),
                size: 52,
                color: Theme.of(context).textTheme.bodySmall?.color,
              ),
              const SizedBox(height: 12),
              Text(
                _getEmptyMessage(type),
                style: Theme.of(context).textTheme.bodyMedium,
              ),
            ],
          ),
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: () => ref.read(tasksProvider.notifier).loadData(),
      child: ListView.builder(
        padding: const EdgeInsets.all(8),
        physics: const AlwaysScrollableScrollPhysics(),
        itemCount: tasks.length,
        itemBuilder: (context, index) {
          final task = tasks[index];
          return AnimatedCard(
            index: index,
            child: SwipeableListItem(
              itemName: task.title,
              onDelete: () {
                HapticFeedback.mediumImpact();
                _deleteTask(task.id);
              },
              child: _buildTaskCard(task, type),
            ),
          );
        },
      ),
    );
  }

  Widget _buildTaskCard(TaskItem task, String type) {
    final isOverdue = type == 'overdue';
    final isCompleted = task.isCompleted;
    final daysOverdue = task.dueDate != null
        ? DateTime.now().difference(task.dueDate!).inDays
        : 0;

    final completedColor = Theme.of(context).brightness == Brightness.dark
        ? LifeFlowPalette.darkSuccess
        : LifeFlowPalette.lightSuccess;

    final overdueColor = Theme.of(context).colorScheme.error;

    final accentColor = isOverdue
        ? overdueColor
        : isCompleted
        ? completedColor
        : Theme.of(context).colorScheme.primary;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      decoration: BoxDecoration(
        color: LifeFlowScreenTheme.tasks(context).card,
        borderRadius: BorderRadius.circular(LifeFlowTheme.radius),
        border: Border.all(color: Theme.of(context).dividerColor, width: 1),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(
              Theme.of(context).brightness == Brightness.dark ? 0.10 : 0.03,
            ),
            blurRadius: 14,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        leading: Checkbox(
          value: task.isCompleted,
          onChanged: (value) {
            HapticFeedback.mediumImpact();
            ref.read(tasksProvider.notifier).toggleComplete(task.id);
            ref.read(dashboardProvider.notifier).loadDashboard();
          },
        ),
        title: Text(
          task.title,
          style: Theme.of(context).textTheme.labelLarge?.copyWith(
            decoration: isCompleted ? TextDecoration.lineThrough : null,
          ),
        ),
        subtitle: Column(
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
                      _formatDate(task.dueDate!),
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: isOverdue ? overdueColor : null,
                      ),
                    ),
                    if (isOverdue) ...[
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          '($daysOverdue ${daysOverdue == 1 ? 'day' : 'days'} overdue)',
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(
                                color: overdueColor,
                                fontWeight: FontWeight.w700,
                              ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            if (task.priority != TaskPriority.low)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: _getPriorityColor(task.priority).withOpacity(0.14),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    _getPriorityName(task.priority),
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: _getPriorityColor(task.priority),
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
          ],
        ),
        trailing: IconButton(
          icon: Icon(Icons.delete, color: Theme.of(context).colorScheme.error),
          onPressed: () {
            HapticFeedback.mediumImpact();
            _showDeleteDialog(task);
          },
        ),
        onTap: () => _showTaskDetails(task),
      ),
    );
  }

  void _showDeleteDialog(TaskItem task) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Task'),
        content: Text('Are you sure you want to delete "${task.title}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              ref.read(tasksProvider.notifier).deleteTask(task.id);
              ref.read(dashboardProvider.notifier).loadDashboard();
              Navigator.pop(context);
            },
            child: Text(
              'Delete',
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          ),
        ],
      ),
    );
  }

  void _showTaskDetails(TaskItem task) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (context) => DraggableScrollableSheet(
        initialChildSize: 0.6,
        minChildSize: 0.4,
        maxChildSize: 0.9,
        expand: false,
        builder: (context, scrollController) => SingleChildScrollView(
          controller: scrollController,
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  task.title,
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                if (task.description != null &&
                    task.description!.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  Text(
                    task.description!,
                    style: Theme.of(context).textTheme.bodyLarge,
                  ),
                ],
                if (task.dueDate != null) ...[
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Icon(
                        Icons.calendar_today,
                        size: 20,
                        color: Theme.of(context).textTheme.bodySmall?.color,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'Due: ${_formatDate(task.dueDate!)}',
                        style: Theme.of(context).textTheme.bodyLarge,
                      ),
                    ],
                  ),
                ],
                const SizedBox(height: 16),
                Row(
                  children: [
                    Icon(
                      Icons.flag,
                      size: 20,
                      color: _getPriorityColor(task.priority),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'Priority: ${_getPriorityName(task.priority)}',
                      style: Theme.of(context).textTheme.bodyLarge,
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () {
                          Navigator.pop(context);
                          _showDeleteDialog(task);
                        },
                        icon: const Icon(Icons.delete),
                        label: const Text('Delete'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: () async {
                          Navigator.pop(context);
                          final result = await Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) =>
                                  AddEditTaskScreen(task: task),
                            ),
                          );
                          if (result == true) {
                            ref.read(tasksProvider.notifier).loadData();
                            ref
                                .read(dashboardProvider.notifier)
                                .loadDashboard();
                          }
                        },
                        icon: const Icon(Icons.edit),
                        label: const Text('Edit'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                if (task.isCompleted)
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: () {
                        ref
                            .read(tasksProvider.notifier)
                            .toggleComplete(task.id);
                        ref.read(dashboardProvider.notifier).loadDashboard();
                        Navigator.pop(context);
                      },
                      icon: const Icon(Icons.replay),
                      label: const Text('Mark Incomplete'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor:
                            Theme.of(context).brightness == Brightness.dark
                            ? LifeFlowPalette.darkWarning
                            : LifeFlowPalette.lightWarning,
                      ),
                    ),
                  )
                else
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: () {
                        HapticFeedback.mediumImpact();
                        ref
                            .read(tasksProvider.notifier)
                            .toggleComplete(task.id);
                        ref.read(dashboardProvider.notifier).loadDashboard();
                        Navigator.pop(context);
                      },
                      icon: const Icon(Icons.check),
                      label: const Text('Complete'),
                    ),
                  ),
                const SizedBox(height: 16),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _deleteTask(int id) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Task'),
        content: const Text('Are you sure you want to delete this task?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(
              foregroundColor: Theme.of(context).colorScheme.error,
            ),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      await ref.read(tasksProvider.notifier).deleteTask(id);
      ref.read(dashboardProvider.notifier).loadDashboard();
    }
  }

  IconData _getEmptyIcon(String type) {
    switch (type) {
      case 'today':
        return Icons.today;
      case 'upcoming':
        return Icons.upcoming;
      case 'overdue':
        return Icons.warning;
      case 'nodate': // ✅ NEW
        return Icons.event_busy;
      case 'completed':
        return Icons.check_circle;
      default:
        return Icons.task;
    }
  }

  String _getEmptyMessage(String type) {
    switch (type) {
      case 'today':
        return 'No tasks for today';
      case 'upcoming':
        return 'No upcoming tasks';
      case 'overdue':
        return 'No overdue tasks';
      case 'nodate':
        return 'No tasks without due dates';
      case 'completed':
        return 'No completed tasks';
      default:
        return 'No tasks';
    }
  }

  String _formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year}';
  }

  String _getPriorityName(TaskPriority priority) {
    switch (priority) {
      case TaskPriority.low:
        return 'Low';
      case TaskPriority.medium:
        return 'Medium';
      case TaskPriority.high:
        return 'High';
    }
  }

  Color _getPriorityColor(TaskPriority priority) {
    switch (priority) {
      case TaskPriority.low:
        return Theme.of(context).brightness == Brightness.dark
            ? LifeFlowPalette.darkPrimary
            : LifeFlowPalette.lightPrimary;
      case TaskPriority.medium:
        return Theme.of(context).brightness == Brightness.dark
            ? LifeFlowPalette.darkWarning
            : LifeFlowPalette.lightWarning;
      case TaskPriority.high:
        return Theme.of(context).colorScheme.error;
    }
  }
}
