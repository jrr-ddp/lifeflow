import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../app/theme/lifeflow_theme.dart';
import '../../data/models/task_item.dart';
import 'manage_recurring_tasks_controller.dart';
import 'recurring_task_delete_sheet.dart';

/// Lists every recurring task series (one card per series, regardless of how
/// many historical occurrences it has) with Pause/Resume and Delete controls,
/// mirroring the money "Recurring Transactions" screen's structure.
class ManageRecurringTasksScreen extends ConsumerStatefulWidget {
  const ManageRecurringTasksScreen({super.key});

  @override
  ConsumerState<ManageRecurringTasksScreen> createState() =>
      _ManageRecurringTasksScreenState();
}

class _ManageRecurringTasksScreenState
    extends ConsumerState<ManageRecurringTasksScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    Future.microtask(() => ref.read(manageRecurringTasksProvider.notifier).loadData());
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(manageRecurringTasksProvider);

    final colors = LifeFlowScreenTheme.tasks(context);

    return Scaffold(
      backgroundColor: colors.body,
      appBar: AppBar(
        backgroundColor: colors.header,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Recurring Tasks', style: TextStyle(fontSize: 20)),
            Text(
              'Pause, resume or delete a recurring series',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.normal,
                color: Theme.of(context).textTheme.bodySmall?.color,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.cleaning_services_outlined),
            tooltip: 'Clean up old duplicates',
            onPressed: _showCleanupDialog,
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          dividerColor: Colors.transparent,
          labelColor: Theme.of(context).colorScheme.primary,
          unselectedLabelColor: Theme.of(context).textTheme.bodySmall?.color,
          indicatorColor: Theme.of(context).colorScheme.primary,
          tabs: [
            Tab(
              text: 'Active',
              icon: Badge(
                label: Text('${state.active.length}'),
                child: const Icon(Icons.repeat),
              ),
            ),
            Tab(
              text: 'Paused',
              icon: Badge(
                label: Text('${state.paused.length}'),
                child: const Icon(Icons.pause_circle),
              ),
            ),
          ],
        ),
      ),
      body: state.isLoading
          ? const Center(child: CircularProgressIndicator())
          : TabBarView(
              controller: _tabController,
              children: [
                _buildList(state.active, emptyText: 'No active recurring tasks'),
                _buildList(state.paused, emptyText: 'No paused recurring tasks'),
              ],
            ),
    );
  }

  Widget _buildList(List<TaskItem> series, {required String emptyText}) {
    if (series.isEmpty) {
      return Center(
        child: Text(emptyText, style: Theme.of(context).textTheme.bodyMedium),
      );
    }
    return RefreshIndicator(
      onRefresh: () => ref.read(manageRecurringTasksProvider.notifier).loadData(),
      child: ListView.builder(
        padding: const EdgeInsets.fromLTRB(0, 10, 0, 24),
        itemCount: series.length,
        itemBuilder: (context, index) => _buildCard(series[index]),
      ),
    );
  }

  Widget _buildCard(TaskItem representative) {
    final isDead = representative.isCompleted;

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            CircleAvatar(
              backgroundColor: Theme.of(context)
                  .colorScheme
                  .primary
                  .withValues(alpha: 0.15),
              child: Icon(
                Icons.repeat,
                color: Theme.of(context).colorScheme.primary,
                size: 20,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    representative.title,
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Flexible(
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(
                            color: Colors.blue.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            _scheduleText(representative),
                            style: const TextStyle(fontSize: 10, color: Colors.blue),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      if (isDead)
                        Flexible(
                          child: Text(
                            'No pending occurrence',
                            style: TextStyle(
                              fontSize: 11,
                              color: Theme.of(context).colorScheme.error,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        )
                      else if (representative.dueDate != null)
                        Flexible(
                          child: Text(
                            'Next: ${DateFormat('d MMM yyyy').format(representative.dueDate!)}',
                            style: const TextStyle(fontSize: 11, color: Colors.grey),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            // A dead series that was never explicitly paused has nothing to
            // pause or resume (no pending occurrence, and none would be
            // generated even on resume — it ended naturally via its end date
            // or occurrence cap). Only keep the switch live when there's a
            // pending occurrence to pause, or a paused series to resume.
            Switch(
              value: !representative.isSeriesPaused,
              onChanged: (!isDead || representative.isSeriesPaused)
                  ? (_) => ref
                      .read(manageRecurringTasksProvider.notifier)
                      .togglePaused(representative)
                  : null,
              activeThumbColor: Colors.green,
            ),
            IconButton(
              icon: Icon(Icons.delete_outline, color: Theme.of(context).colorScheme.error),
              tooltip: 'Delete',
              onPressed: () => showTaskDeleteOptions(context, ref, representative),
            ),
          ],
        ),
      ),
    );
  }

  String _scheduleText(TaskItem t) {
    if (t.recurrenceType == RecurrenceType.weekly && t.recurrenceDays.length > 1) {
      const names = {1: 'Mon', 2: 'Tue', 3: 'Wed', 4: 'Thu', 5: 'Fri', 6: 'Sat', 7: 'Sun'};
      final sorted = [...t.recurrenceDays]..sort();
      return sorted.map((d) => names[d] ?? '?').join(', ');
    }
    final unit = switch (t.recurrenceType) {
      RecurrenceType.daily => t.recurrenceInterval == 1 ? 'day' : 'days',
      RecurrenceType.weekly => t.recurrenceInterval == 1 ? 'week' : 'weeks',
      RecurrenceType.biweekly => '2 weeks',
      RecurrenceType.monthly => t.recurrenceInterval == 1 ? 'month' : 'months',
      RecurrenceType.yearly => t.recurrenceInterval == 1 ? 'year' : 'years',
    };
    return 'Every ${t.recurrenceInterval > 1 && t.recurrenceType != RecurrenceType.biweekly ? '${t.recurrenceInterval} ' : ''}$unit';
  }

  Future<void> _showCleanupDialog() async {
    final notifier = ref.read(manageRecurringTasksProvider.notifier);
    final candidates = await notifier.findCleanupCandidates();

    if (!mounted) return;

    if (candidates.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No duplicate recurring records found')),
      );
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Clean up old duplicates'),
        content: Text(
          'Found ${candidates.length} old recurring task record(s) with no pending '
          'occurrence, left behind by a past backup-restore issue.\n\n'
          'Deleting them will not affect any active recurring task — only fully '
          'finished, duplicate series with nothing left to do.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text('Delete ${candidates.length}',
                style: TextStyle(color: Theme.of(ctx).colorScheme.error)),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    final deleted = await notifier.cleanupDuplicates();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Removed $deleted duplicate record(s)')),
    );
  }
}
