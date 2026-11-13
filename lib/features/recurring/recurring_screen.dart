import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lifeflow/data/models/currency_model.dart';
import 'package:lifeflow/data/models/transaction.dart';
import 'package:lifeflow/services/currency_service.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'recurring_controller.dart';
import 'add_recurring_screen.dart';
import '../../app/theme/lifeflow_theme.dart';
import '../../core/widgets/lifeflow_fab.dart';
import '../../data/models/recurring_transaction.dart';
import '../../core/widgets/icon_picker.dart';
import '../../data/repositories/category_repository.dart';
import '../../data/models/category.dart';
import '../../core/config/premium_config.dart';
import '../../core/widgets/premium_gate.dart';

class RecurringScreen extends ConsumerStatefulWidget {
  const RecurringScreen({super.key});

  @override
  ConsumerState<RecurringScreen> createState() => _RecurringScreenState();
}

class _RecurringScreenState extends ConsumerState<RecurringScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final _categoryRepo = CategoryRepository();
  Map<int, Category> _categoryCache = {};

  @override
  void initState() {
    super.initState();

    // Show help tooltip on first visit
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final prefs = SharedPreferences.getInstance();
      prefs.then((p) {
        if (!(p.getBool('recurring_help_shown') ?? false)) {
          _showHelpDialog();
          p.setBool('recurring_help_shown', true);
        }
      });
    });

    _tabController = TabController(length: 2, vsync: this);
    _loadCategories();

    Future.microtask(() {
      ref.read(recurringProvider.notifier).loadData();
    });
  }

  Future<void> _loadCategories() async {
    try {
      final categories = await _categoryRepo.getAll();
      if (mounted) {
        setState(() {
          _categoryCache = {for (var cat in categories) cat.id: cat};
        });
      }
    } catch (_) {
      // DB not yet available (e.g., test environment) — continue without the cache
    }
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(recurringProvider);

    final colors = LifeFlowScreenTheme.money(context);

    return Scaffold(
      backgroundColor: colors.body,
      appBar: AppBar(
        backgroundColor: colors.header,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        title: Column(
          // ✅ Use Column for title + subtitle
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Recurring Transactions',
              style: TextStyle(fontSize: 20),
            ),
            Text(
              'Auto-create income & expenses', // ✅ Subtitle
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
            icon: const Icon(Icons.refresh),
            onPressed: () async {
              final count = await ref
                  .read(recurringProvider.notifier)
                  .generateDueTransactions();

              if (!mounted) return;

              if (count > 0) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('Generated $count transaction(s)'),
                    backgroundColor: Colors.green,
                  ),
                );
              } else {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('No transactions due')),
                );
              }
            },
            tooltip: 'Generate Due Transactions',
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
                label: Text('${state.activeRecurring.length}'),
                child: const Icon(Icons.check_circle),
              ),
            ),
            Tab(
              text: 'Inactive',
              icon: Badge(
                label: Text('${state.inactiveRecurring.length}'),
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
                _buildRecurringList(state.activeRecurring, true),
                _buildRecurringList(state.inactiveRecurring, false),
              ],
            ),
      floatingActionButton: PremiumLimitGate(
        featureName: 'recurring transactions',
        currentCount: state.recurring.length,
        freeLimit: PremiumConfig.freeRecurringLimit,
        child: LifeFlowFab(
          icon: Icons.add,
          label: 'Add Recurring',
          onPressed: () async {
            final result = await Navigator.push(
              context,
              MaterialPageRoute(builder: (context) => const AddRecurringScreen()),
            );

            if (result == true) {
              ref.read(recurringProvider.notifier).loadData();
            }
          },
        ),
      ),
    );
  }

  Widget _buildRecurringList(
    List<RecurringTransaction> recurring,
    bool isActive,
  ) {
    if (recurring.isEmpty) {
      return _buildEmptyState();
      // return Center(
      //   child: Column(
      //     mainAxisAlignment: MainAxisAlignment.center,
      //     children: [
      //       Icon(
      //         isActive ? Icons.repeat : Icons.pause_circle,
      //         size: 64,
      //         color: Colors.grey,
      //       ),
      //       const SizedBox(height: 16),
      //       Text(
      //         isActive
      //             ? 'No active recurring transactions'
      //             : 'No inactive recurring transactions',
      //         style: const TextStyle(color: Colors.grey),
      //       ),
      //     ],
      //   ),
      // );
    }

    return RefreshIndicator(
      onRefresh: () => ref.read(recurringProvider.notifier).loadData(),
      child: ListView.builder(
        padding: const EdgeInsets.fromLTRB(0, 10, 0, 96),
        itemCount: recurring.length,
        itemBuilder: (context, index) {
          final item = recurring[index];
          return _buildRecurringCard(item);
        },
      ),
    );
  }

  Widget _buildRecurringCard(RecurringTransaction recurring) {
    final category = _categoryCache[recurring.categoryId];
    final isIncome = recurring.type == TransactionType.income;

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: InkWell(
        onTap: () => _showRecurringDetails(recurring),
        borderRadius: BorderRadius.circular(LifeFlowTheme.radius),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              // Icon
              CircleAvatar(
                backgroundColor: isIncome
                    ? Colors.green.withValues(alpha: 0.2)
                    : Colors.red.withValues(alpha: 0.2),
                child: Icon(
                  category != null
                      ? IconPicker.getIcon(category.iconKey)
                      : (isIncome ? Icons.add : Icons.remove),
                  color: isIncome ? Colors.green : Colors.red,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),

              // Content
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Title
                    Text(
                      recurring.title,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),

                    // Category
                    if (category != null)
                      Text(
                        category.name,
                        style: const TextStyle(
                          fontSize: 12,
                          color: Colors.grey,
                        ),
                      ),
                    const SizedBox(height: 4),

                    // Frequency & Next Due (wraps on narrow screens)
                    Wrap(
                      spacing: 0,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.blue.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            _getFrequencyName(recurring.frequency),
                            style: const TextStyle(
                              fontSize: 10,
                              color: Colors.blue,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        if (recurring.nextDueDate != null)
                          Text(
                            'Next: ${_formatDate(recurring.nextDueDate!)}',
                            style: const TextStyle(
                              fontSize: 11,
                              color: Colors.grey,
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),

              // Amount
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _buildCurrencySymbol(recurring.currency, isIncome),
                      const SizedBox(width: 4),
                      Text(
                        Currencies.fromCode(
                          recurring.currency,
                        ).format(recurring.amount, showSymbol: false),
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: isIncome ? Colors.green : Colors.red,
                        ),
                      ),
                    ],
                  ),
                  if (recurring.currency != CurrencyService.instance.code)
                    Text(
                      recurring.currency,
                      style: TextStyle(
                        fontSize: 10,
                        color: (isIncome ? Colors.green : Colors.red)
                            .withValues(alpha: 0.7),
                      ),
                    ),
                  Switch(
                    value: recurring.isActive,
                    onChanged: (value) {
                      ref
                          .read(recurringProvider.notifier)
                          .toggleActive(recurring.id);
                    },
                    activeThumbColor: Colors.green,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showRecurringDetails(RecurringTransaction recurring) {
    final category = _categoryCache[recurring.categoryId];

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
                  recurring.title,
                  style: const TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 16),
                _DetailRow(
                  icon: Icons.category,
                  label: 'Category',
                  value: category?.name ?? 'Unknown',
                ),
                _DetailRow(
                  icon: Icons.attach_money,
                  label: 'Amount',
                  value: Currencies.fromCode(
                    recurring.currency,
                  ).format(recurring.amount),
                ),
                _DetailRow(
                  icon: Icons.repeat,
                  label: 'Frequency',
                  value: _getFrequencyName(recurring.frequency),
                ),
                _DetailRow(
                  icon: Icons.calendar_today,
                  label: 'Start Date',
                  value: _formatDate(recurring.startDate),
                ),
                if (recurring.endDate != null)
                  _DetailRow(
                    icon: Icons.event,
                    label: 'End Date',
                    value: _formatDate(recurring.endDate!),
                  ),
                if (recurring.nextDueDate != null)
                  _DetailRow(
                    icon: Icons.upcoming,
                    label: 'Next Due',
                    value: _formatDate(recurring.nextDueDate!),
                  ),
                if (recurring.lastGeneratedDate != null)
                  _DetailRow(
                    icon: Icons.history,
                    label: 'Last Generated',
                    value: _formatDate(recurring.lastGeneratedDate!),
                  ),
                _DetailRow(
                  icon: Icons.info,
                  label: 'Status',
                  value: recurring.isActive ? 'Active' : 'Inactive',
                ),
                const SizedBox(height: 24),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () {
                          Navigator.pop(context);
                          _showDeleteDialog(recurring);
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
                                  AddRecurringScreen(recurring: recurring),
                            ),
                          );
                          if (result == true) {
                            ref.read(recurringProvider.notifier).loadData();
                          }
                        },
                        icon: const Icon(Icons.edit),
                        label: const Text('Edit'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return LayoutBuilder(
      builder: (context, constraints) {
        return SingleChildScrollView(
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: constraints.maxHeight),
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    // Icon
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: Theme.of(
                          context,
                        ).colorScheme.primary.withValues(alpha: 0.15),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.repeat,
                        size: 48,
                        color: Theme.of(context).colorScheme.primary,
                      ),
                    ),
                    const SizedBox(height: 20),
                    // Title
                    Text(
                      'Auto Transactions',
                      style: Theme.of(context).textTheme.headlineSmall
                          ?.copyWith(
                            fontWeight: FontWeight.bold,
                            color: isDark ? Colors.white : Colors.black,
                          ),
                    ),
                    const SizedBox(height: 8),
                    // Description
                    Text(
                      'Automatically create transactions on schedule',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: Theme.of(context).textTheme.bodySmall?.color,
                      ),
                    ),
                    const SizedBox(height: 20),
                    // Use Cases Card
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Theme.of(
                          context,
                        ).colorScheme.primary.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: Theme.of(
                            context,
                          ).colorScheme.primary.withValues(alpha: 0.3),
                        ),
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(
                                Icons.info_outline,
                                color: Theme.of(context).colorScheme.primary,
                                size: 20,
                              ),
                              const SizedBox(width: 8),
                              Text(
                                'Perfect for:',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: isDark ? Colors.white : Colors.black87,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          _UseCaseRow(
                            icon: Icons.payments,
                            text: 'Monthly salary',
                          ),
                          _UseCaseRow(icon: Icons.coffee, text: 'Daily coffee'),
                          _UseCaseRow(
                            icon: Icons.shopping_cart,
                            text: 'Weekly groceries',
                          ),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              Icon(
                                Icons.receipt_long,
                                color: Colors.orange,
                                size: 20,
                              ),
                              const SizedBox(width: 8),
                              Flexible(
                                // ✅ Changed from regular child
                                child: Text(
                                  'Not for bills?',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: isDark
                                        ? Colors.white
                                        : Colors.black87,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Use "Bills & Reminders" instead.',
                            style: TextStyle(
                              fontSize: 13,
                              color: Theme.of(
                                context,
                              ).textTheme.bodySmall?.color,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                  ],
                ),
              ),
            ),
          );
      },
    );
  }

  void _showDeleteDialog(RecurringTransaction recurring) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Recurring Transaction'),
        content: Text(
          'Are you sure you want to delete "${recurring.title}"?\n\n'
          'This will not delete already generated transactions.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              ref
                  .read(recurringProvider.notifier)
                  .deleteRecurring(recurring.id);
              Navigator.pop(context);
            },
            child: const Text('Delete', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }

  void _showHelpDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Row(
          children: [
            Icon(Icons.repeat, color: Theme.of(context).colorScheme.primary),
            SizedBox(width: 12),
            Expanded(child: Text('Auto Transactions')),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Automatically create transactions on schedule.',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            SizedBox(height: 16),
            Text(
              '✅ Use for:\n  • Monthly salary\n  • Daily expenses\n  • Weekly groceries',
            ),
            SizedBox(height: 12),
            Text('❌ Not for bills?\n  Use "Bills & Reminders" instead!'),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Got it!'),
          ),
        ],
      ),
    );
  }

  String _getFrequencyName(RecurringFrequency frequency) {
    switch (frequency) {
      case RecurringFrequency.daily:
        return 'Daily';
      case RecurringFrequency.weekly:
        return 'Weekly';
      case RecurringFrequency.biWeekly:
        return 'Bi-weekly';
      case RecurringFrequency.monthly:
        return 'Monthly';
      case RecurringFrequency.quarterly:
        return 'Quarterly';
      case RecurringFrequency.semiAnnually:
        return 'Semi-annually';
      case RecurringFrequency.yearly:
        return 'Yearly';
    }
  }

  String _formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year}';
  }

  Widget _buildCurrencySymbol(String currencyCode, bool isIncome) {
    final currency = Currencies.fromCode(currencyCode);
    final color = isIncome ? Colors.green : Colors.red;

    if (currency.pngAsset != null) {
      return Image.asset(
        currency.pngAsset!,
        width: 14,
        height: 14,
        color: color,
        colorBlendMode: BlendMode.srcIn,
      );
    } else {
      return Text(
        currency.symbol,
        style: TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.bold,
          color: color,
        ),
      );
    }
  }
}

class _DetailRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _DetailRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: Colors.grey),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(fontSize: 12, color: Colors.grey),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _UseCaseRow extends StatelessWidget {
  final IconData icon;
  final String text;

  const _UseCaseRow({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Icon(icon, size: 16, color: Colors.green),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                fontSize: 13,
                color: Theme.of(context).textTheme.bodyMedium?.color,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
