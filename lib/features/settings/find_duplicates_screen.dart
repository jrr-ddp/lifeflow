import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../app/theme/lifeflow_theme.dart';
import '../../core/utils/duplicate_transactions.dart';
import '../../data/repositories/account_repository.dart';
import '../../data/repositories/category_repository.dart';
import '../../data/repositories/transaction_repository.dart';
import '../dashboard/dashboard_conroller.dart';
import '../money/money_controller.dart';

/// Settings → Find duplicates. Lists transactions that look like copies
/// (same type, day, amount, currency, category and note). Copies that are
/// clearly accidental are pre-ticked; nothing is deleted until the user
/// confirms.
class FindDuplicatesScreen extends ConsumerStatefulWidget {
  const FindDuplicatesScreen({super.key});

  @override
  ConsumerState<FindDuplicatesScreen> createState() =>
      _FindDuplicatesScreenState();
}

class _FindDuplicatesScreenState extends ConsumerState<FindDuplicatesScreen> {
  final _repo = TransactionRepository();
  bool _loading = true;
  bool _deleting = false;
  List<DuplicateGroup> _groups = [];
  final Set<int> _selected = {};
  Map<int, String> _accountNames = {};
  Map<int, String> _categoryNames = {};

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final all = await _repo.getAll();
    final accounts = await AccountRepository().getAllIncludingArchived();
    final categories = await CategoryRepository().getAll();
    final groups = findDuplicateGroups(all);
    if (!mounted) return;
    setState(() {
      _groups = groups;
      _accountNames = {for (final a in accounts) a.id: a.name};
      _categoryNames = {for (final c in categories) c.id: c.name};
      _selected
        ..clear()
        ..addAll(groups.expand((g) => g.suggestedRemovals));
      _loading = false;
    });
  }

  Future<void> _deleteSelected() async {
    final count = _selected.length;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Remove $count transaction${count == 1 ? '' : 's'}?'),
        content: const Text(
          'The ticked copies are deleted. The other copy in each group stays. '
          'Make a backup first if you are unsure.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(ctx).colorScheme.error,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Remove'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;

    setState(() => _deleting = true);
    for (final id in _selected.toList()) {
      await _repo.delete(id);
    }
    ref.read(moneyProvider.notifier).loadData();
    ref.read(dashboardProvider.notifier).loadDashboard();
    if (!mounted) return;
    setState(() => _deleting = false);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Removed $count duplicate${count == 1 ? '' : 's'}')),
    );
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    final colors = LifeFlowScreenTheme.services(context);
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: colors.body,
      appBar: AppBar(
        backgroundColor: colors.header,
        surfaceTintColor: Colors.transparent,
        title: const Text('Find duplicates'),
      ),
      bottomNavigationBar: _groups.isEmpty || _loading
          ? null
          : SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                child: FilledButton.icon(
                  onPressed:
                      _selected.isEmpty || _deleting ? null : _deleteSelected,
                  icon: _deleting
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.delete_outline),
                  label: Text(
                    _selected.isEmpty
                        ? 'Tick the copies to remove'
                        : 'Remove ${_selected.length} selected',
                  ),
                ),
              ),
            ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _groups.isEmpty
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(32),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.check_circle_outline,
                            size: 56, color: theme.colorScheme.primary),
                        const SizedBox(height: 12),
                        Text('No duplicates found',
                            style: theme.textTheme.titleMedium),
                        const SizedBox(height: 6),
                        Text(
                          'No two transactions share the same day, amount, '
                          'category and note.',
                          textAlign: TextAlign.center,
                          style: theme.textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                  itemCount: _groups.length + 1,
                  itemBuilder: (context, i) {
                    if (i == 0) return _intro(theme);
                    return _groupCard(_groups[i - 1], colors, theme);
                  },
                ),
    );
  }

  Widget _intro(ThemeData theme) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Text(
          '${_groups.length} group${_groups.length == 1 ? '' : 's'} of matching '
          'transactions. Copies without an account and extra auto-generated '
          'entries are ticked for you — check each group, then remove. '
          'Two identical purchases on one day can be real, so those are '
          'left for you to decide.',
          style: theme.textTheme.bodySmall,
        ),
      );

  Widget _groupCard(
    DuplicateGroup group,
    LifeFlowScreenColors colors,
    ThemeData theme,
  ) {
    final first = group.items.first;
    final money = NumberFormat('#,##0.00').format(first.amount);
    final note = (first.note ?? '').trim();

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: colors.card,
        borderRadius: BorderRadius.circular(LifeFlowTheme.radius),
        border: Border.all(color: theme.dividerColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 4),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${DateFormat('EEE, d MMM yyyy').format(first.date)} · '
                  '$money ${first.currency}',
                  style: theme.textTheme.titleSmall
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 2),
                Text(
                  '${_categoryNames[first.categoryId] ?? 'Unknown category'}'
                  '${note.isEmpty ? '' : ' · ${note.replaceAll('\n', ' ')}'}',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall,
                ),
              ],
            ),
          ),
          for (final t in group.items)
            CheckboxListTile(
              dense: true,
              value: _selected.contains(t.id),
              onChanged: _deleting
                  ? null
                  : (v) => setState(() {
                        if (v == true) {
                          _selected.add(t.id);
                        } else {
                          _selected.remove(t.id);
                        }
                      }),
              title: Text(
                t.accountId == null
                    ? 'No account'
                    : (_accountNames[t.accountId] ?? 'Deleted account'),
              ),
              subtitle: Text(
                _selected.contains(t.id) ? 'Will be removed' : 'Keep',
                style: TextStyle(
                  color: _selected.contains(t.id)
                      ? theme.colorScheme.error
                      : theme.textTheme.bodySmall?.color,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
