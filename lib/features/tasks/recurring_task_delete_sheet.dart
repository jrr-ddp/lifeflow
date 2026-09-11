import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/models/task_item.dart';
import '../dashboard/dashboard_conroller.dart';
import 'tasks_controller.dart';

/// Single entry-point for deleting a task, shared by the task list and the
/// calendar view. Shows a simple confirm dialog for non-recurring or already
/// completed tasks; shows a three-choice bottom sheet for an active recurring
/// task: this occurrence only, this and future, or the entire series
/// (including completed history — for permanently removing a recurring task
/// you no longer want, or cleaning up an old duplicate series).
void showTaskDeleteOptions(BuildContext context, WidgetRef ref, TaskItem task) {
  if (!task.isRecurring || task.isCompleted) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Delete Task'),
        content: Text('Delete "${task.title}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              ref.read(tasksProvider.notifier).deleteTask(task.id);
              ref.read(dashboardProvider.notifier).loadDashboard();
            },
            child: Text('Delete',
                style: TextStyle(color: Theme.of(context).colorScheme.error)),
          ),
        ],
      ),
    );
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
              'This is a recurring task. What would you like to delete?',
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
                      .errorContainer
                      .withValues(alpha: 0.5),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(Icons.event,
                    color: Theme.of(context).colorScheme.error),
              ),
              title: const Text('This occurrence only'),
              subtitle: const Text(
                  'Remove this task — the series continues from the next scheduled date'),
              onTap: () {
                Navigator.pop(ctx);
                ref.read(tasksProvider.notifier).deleteThisOnlyRecurring(task.id);
                ref.read(dashboardProvider.notifier).loadDashboard();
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
                      .errorContainer
                      .withValues(alpha: 0.5),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(Icons.delete_forever,
                    color: Theme.of(context).colorScheme.error),
              ),
              title: const Text('This and all future occurrences'),
              subtitle: const Text(
                  'Remove this task and all upcoming tasks in the series'),
              onTap: () {
                Navigator.pop(ctx);
                ref.read(tasksProvider.notifier).deleteThisAndFuture(task.id);
                ref.read(dashboardProvider.notifier).loadDashboard();
              },
            ),
            if (task.seriesId != null) ...[
              const Divider(height: 8),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Theme.of(context)
                        .colorScheme
                        .errorContainer
                        .withValues(alpha: 0.7),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(Icons.delete_sweep,
                      color: Theme.of(context).colorScheme.error),
                ),
                title: const Text('Entire series (including history)'),
                subtitle: const Text(
                    'Permanently remove every past and upcoming task in this series'),
                onTap: () {
                  Navigator.pop(ctx);
                  ref
                      .read(tasksProvider.notifier)
                      .deleteEntireSeries(task.seriesId!);
                  ref.read(dashboardProvider.notifier).loadDashboard();
                },
              ),
            ],
            const SizedBox(height: 4),
          ],
        ),
      ),
    ),
  );
}
