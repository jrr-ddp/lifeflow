import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lifeflow/features/tasks/add_edit_task_screen.dart';
import 'tasks_controller.dart';
import '../../data/models/task_item.dart';
import '../dashboard/dashboard_conroller.dart';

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

    return Scaffold(
      appBar: AppBar(
        title: const Text('Tasks'),
        bottom: TabBar(
          controller: _tabController,
          isScrollable: false,
          tabAlignment: TabAlignment.fill,
          tabs: [
            Tab(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Badge(
                    isLabelVisible: state.todayTasks.length > 0,
                    label: Text('${state.todayTasks.length}'),
                    child: const Icon(Icons.today, size: 20),
                  ),
                  const SizedBox(height: 2),
                  const Text('Today', style: TextStyle(fontSize: 8)),
                ],
              ),
            ),
            Tab(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Badge(
                    label: Text('${state.upcomingTasks.length}'),
                    child: const Icon(Icons.upcoming, size: 20),
                  ),
                  const SizedBox(height: 2),
                  const Text('Upcoming', style: TextStyle(fontSize: 8)),
                ],
              ),
            ),
            Tab(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Badge(
                    label: Text('${state.overdueTasks.length}'),
                    backgroundColor: Colors.red,
                    child: const Icon(Icons.warning, size: 20),
                  ),
                  const SizedBox(height: 2),
                  const Text('Overdue', style: TextStyle(fontSize: 8)),
                ],
              ),
            ),
            Tab(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Badge(
                    label: Text('${state.noDateTasks.length}'),
                    child: const Icon(Icons.event_busy, size: 20),
                  ),
                  const SizedBox(height: 2),
                  const Text('No Date', style: TextStyle(fontSize: 8)),
                ],
              ),
            ),
            Tab(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Badge(
                    label: Text('${state.completedTasks.length}'),
                    child: const Icon(Icons.check_circle, size: 20),
                  ),
                  const SizedBox(height: 2),
                  const Text('Completed', style: TextStyle(fontSize: 8)),
                ],
              ),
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
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(_getEmptyIcon(type), size: 64, color: Colors.grey),
            const SizedBox(height: 16),
            Text(
              _getEmptyMessage(type),
              style: const TextStyle(color: Colors.grey),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: () => ref.read(tasksProvider.notifier).loadData(),
      child: ListView.builder(
        padding: const EdgeInsets.all(8),
        itemCount: tasks.length,
        itemBuilder: (context, index) {
          final task = tasks[index];
          return _buildTaskCard(task, type);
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

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      color: isOverdue
          ? Colors.red.withOpacity(0.1)
          : isCompleted
          ? Colors.green.withOpacity(0.1)
          : null,
      child: ListTile(
        leading: Checkbox(
          value: task.isCompleted,
          onChanged: (value) {
            ref.read(tasksProvider.notifier).toggleComplete(task.id);
            ref.read(dashboardProvider.notifier).loadDashboard();
          },
        ),
        title: Text(
          task.title,
          style: TextStyle(
            decoration: isCompleted ? TextDecoration.lineThrough : null,
            fontWeight: FontWeight.w600,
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
                  style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                ),
              ),
            if (task.dueDate != null)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Row(
                  children: [
                    Icon(
                      Icons.calendar_today,
                      size: 12,
                      color: isOverdue ? Colors.red : Colors.grey,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      _formatDate(task.dueDate!),
                      style: TextStyle(
                        fontSize: 11,
                        color: isOverdue ? Colors.red : Colors.grey,
                      ),
                    ),
                    if (isOverdue) ...[
                      const SizedBox(width: 8),
                      Text(
                        '($daysOverdue ${daysOverdue == 1 ? 'day' : 'days'} overdue)',
                        style: const TextStyle(
                          fontSize: 11,
                          color: Colors.red,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            if (task.priority != TaskPriority.low)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: _getPriorityColor(task.priority).withOpacity(0.2),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    _getPriorityName(task.priority),
                    style: TextStyle(
                      fontSize: 10,
                      color: _getPriorityColor(task.priority),
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
          ],
        ),
        trailing: IconButton(
          icon: const Icon(Icons.delete, color: Colors.red),
          onPressed: () => _showDeleteDialog(task),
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
            child: const Text('Delete', style: TextStyle(color: Colors.red)),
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
                  style: const TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                if (task.description != null &&
                    task.description!.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  Text(task.description!, style: const TextStyle(fontSize: 16)),
                ],
                if (task.dueDate != null) ...[
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      const Icon(Icons.calendar_today, size: 20),
                      const SizedBox(width: 8),
                      Text(
                        'Due: ${_formatDate(task.dueDate!)}',
                        style: const TextStyle(fontSize: 16),
                      ),
                    ],
                  ),
                ],
                const SizedBox(height: 16),
                Row(
                  children: [
                    const Icon(Icons.flag, size: 20),
                    const SizedBox(width: 8),
                    Text(
                      'Priority: ${_getPriorityName(task.priority)}',
                      style: const TextStyle(fontSize: 16),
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
                        foregroundColor: Colors.orange,
                      ),
                    ),
                  )
                else
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: () {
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
        return Colors.blue;
      case TaskPriority.medium:
        return Colors.orange;
      case TaskPriority.high:
        return Colors.red;
    }
  }
}
