import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lifeflow/features/dashboard/dashboard_conroller.dart';
import 'package:lifeflow/features/money/recurring_transactions_tab.dart';
import 'package:lifeflow/features/recurring/add_recurring_screen.dart';
import 'package:lifeflow/services/currency_service.dart';
import 'package:lifeflow/data/models/currency_model.dart';
import 'money_controller.dart';
import 'add_transaction_screen.dart';
import '../../data/models/transaction.dart';
import 'reports_screen.dart';
import '../../core/widgets/icon_picker.dart';
import '../../data/repositories/category_repository.dart';
import '../../data/models/category.dart';
import '../../core/widgets/swipeable_widgets.dart';
import 'package:flutter/services.dart';
import 'package:lifeflow/app/theme/lifeflow_theme.dart';

class MoneyScreen extends ConsumerStatefulWidget {
  const MoneyScreen({super.key});

  @override
  ConsumerState<MoneyScreen> createState() => _MoneyScreenState();
}

class _MoneyScreenState extends ConsumerState<MoneyScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final _categoryRepo = CategoryRepository();
  Map<int, Category> _categoryCache = {};

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
    _loadCategories();

    Future.microtask(() {
      ref.read(moneyProvider.notifier).loadData();
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadCategories() async {
    final categories = await _categoryRepo.getAll();
    setState(() {
      _categoryCache = {for (var cat in categories) cat.id: cat};
    });
  }

  Future<void> _deleteTransaction(int id) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Transaction'),
        content: const Text('Are you sure?'),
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
      ref.read(moneyProvider.notifier).deleteTransaction(id);
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(moneyProvider);
    final colors = LifeFlowScreenTheme.money(context);

    return Scaffold(
      backgroundColor: colors.body,
      appBar: AppBar(
        backgroundColor: colors.header,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        title: const Text('Money'),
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
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Badge(
                    label: Text('${state.expenses.length}'),
                    child: const Icon(Icons.remove_circle_outline),
                  ),
                  const SizedBox(height: 4),
                  const Text('Expenses', style: TextStyle(fontSize: 11)),
                ],
              ),
            ),
            Tab(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Badge(
                    label: Text('${state.incomes.length}'),
                    child: const Icon(Icons.add_circle_outline),
                  ),
                  const SizedBox(height: 4),
                  const Text('Income', style: TextStyle(fontSize: 11)),
                ],
              ),
            ),
            const Tab(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.bar_chart),
                  SizedBox(height: 4),
                  Text('Reports', style: TextStyle(fontSize: 11)),
                ],
              ),
            ),
            const Tab(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.repeat),
                  SizedBox(height: 4),
                  Text('Recurring', style: TextStyle(fontSize: 11)),
                ],
              ),
            ),
          ],
        ),
      ),

      body: state.isLoading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                // Month Header
                AnimatedBuilder(
                  animation: _tabController,
                  builder: (context, child) {
                    if (_tabController.index < 3) {
                      return _buildMonthHeader(state);
                    }
                    return const SizedBox.shrink();
                  },
                ),

                // Month Summary
                AnimatedBuilder(
                  animation: _tabController,
                  builder: (context, child) {
                    if (_tabController.index < 2) {
                      return _buildMonthSummary(state);
                    }
                    return const SizedBox.shrink();
                  },
                ),

                // Tab Content
                Expanded(
                  child: TabBarView(
                    controller: _tabController,
                    children: [
                      _buildTransactionsList(
                        state.expenses,
                        TransactionType.expense,
                      ),
                      _buildTransactionsList(
                        state.incomes,
                        TransactionType.income,
                      ),
                      const ReportsScreen(),
                      const RecurringTransactionsTab(),
                    ],
                  ),
                ),
              ],
            ),
      floatingActionButton: FloatingActionButton(
        onPressed: () async {
          if (_tabController.index == 3) {
            final result = await Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => const AddRecurringScreen(),
              ),
            );
            if (result == true) {
              // Refresh recurring if needed
            }
            return;
          }

          TransactionType? initialType;
          if (_tabController.index == 0) {
            initialType = TransactionType.expense;
          } else if (_tabController.index == 1) {
            initialType = TransactionType.income;
          }

          final result = await Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) =>
                  AddTransactionScreen(initialType: initialType),
            ),
          );

          if (result == true) {
            _loadData();
          }
        },
        child: const Icon(Icons.add),
      ),
    );
  }

  Widget _buildMonthHeader(MoneyState state) {
    final monthNames = [
      'January',
      'February',
      'March',
      'April',
      'May',
      'June',
      'July',
      'August',
      'September',
      'October',
      'November',
      'December',
    ];

    final colors = LifeFlowScreenTheme.money(context);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      color: colors.header,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          IconButton(
            icon: const Icon(Icons.chevron_left),
            padding: const EdgeInsets.all(12),
            constraints: const BoxConstraints(),
            onPressed: () {
              final newMonth = DateTime(
                state.selectedMonth.year,
                state.selectedMonth.month - 1,
              );
              ref.read(moneyProvider.notifier).changeMonth(newMonth);
            },
          ),
          Text(
            '${monthNames[state.selectedMonth.month - 1]} ${state.selectedMonth.year}',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          IconButton(
            icon: const Icon(Icons.chevron_right),
            padding: const EdgeInsets.all(12),
            constraints: const BoxConstraints(),
            onPressed: () {
              final newMonth = DateTime(
                state.selectedMonth.year,
                state.selectedMonth.month + 1,
              );
              ref.read(moneyProvider.notifier).changeMonth(newMonth);
            },
          ),
        ],
      ),
    );
  }

  Widget _buildMonthSummary(MoneyState state) {
    final colors = LifeFlowScreenTheme.money(context);

    return Container(
      color: colors.body,
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: colors.card,
          borderRadius: BorderRadius.circular(LifeFlowTheme.radius),
          border: Border.all(color: Theme.of(context).dividerColor, width: 1),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(
                Theme.of(context).brightness == Brightness.dark ? 0.12 : 0.03,
              ),
              blurRadius: 14,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            _buildSummaryItem(
              'Income',
              state.totalIncome,
              Theme.of(context).brightness == Brightness.dark
                  ? LifeFlowPalette.darkSuccess
                  : LifeFlowPalette.lightSuccess,
            ),
            _buildSummaryItem(
              'Expense',
              state.totalExpense,
              Theme.of(context).brightness == Brightness.dark
                  ? LifeFlowPalette.darkDanger
                  : LifeFlowPalette.lightDanger,
            ),
            _buildSummaryItem(
              'Balance',
              state.totalIncome - state.totalExpense,
              Theme.of(context).brightness == Brightness.dark
                  ? LifeFlowPalette.darkPrimary
                  : LifeFlowPalette.lightPrimary,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSummaryItem(String label, double amount, Color color) {
    return Column(
      children: [
        Text(label, style: Theme.of(context).textTheme.bodySmall),
        const SizedBox(height: 6),
        Text(
          amount.toStringAsFixed(2),
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w700,
            color: color,
          ),
        ),
      ],
    );
  }

  Future<void> _loadData() async {
    await ref.read(moneyProvider.notifier).loadData();
    await ref.read(dashboardProvider.notifier).loadDashboard();
  }

  Widget _buildTransactionsList(
    List<Transaction> transactions,
    TransactionType type,
  ) {
    final state = ref.watch(moneyProvider);
    return Column(
      children: [
        // Quick Add Section
        _buildQuickAdd(state, type),

        // Transaction List
        Expanded(
          child: transactions.isEmpty
              ? Center(
                  child: Container(
                    margin: const EdgeInsets.all(24),
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      color: LifeFlowScreenTheme.money(context).card,
                      borderRadius: BorderRadius.circular(LifeFlowTheme.radius),
                      border: Border.all(
                        color: Theme.of(context).dividerColor,
                        width: 1,
                      ),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          type == TransactionType.expense
                              ? Icons.remove_circle_outline
                              : Icons.add_circle_outline,
                          size: 52,
                          color: Theme.of(context).textTheme.bodySmall?.color,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          type == TransactionType.expense
                              ? 'No expenses this month'
                              : 'No income this month',
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                      ],
                    ),
                  ),
                )
              : RefreshIndicator(
                  onRefresh: _loadData,
                  child: ListView.builder(
                    itemCount: transactions.length,
                    itemBuilder: (context, index) {
                      final transaction = transactions[index];
                      return AnimatedCard(
                        index: index,
                        child: SwipeableListItem(
                          itemName: '${transaction.amount}',
                          onDelete: () {
                            HapticFeedback.mediumImpact();
                            _deleteTransaction(transaction.id);
                          },
                          child: _buildTransactionTile(transaction),
                        ),
                      );
                    },
                  ),
                ),
        ),
      ],
    );
  }

  // ✅ UPDATED: Transaction tile with currency from transaction
  Widget _buildTransactionTile(Transaction transaction) {
    final state = ref.watch(moneyProvider);
    final category = state.categories.firstWhere(
      (c) => c.id == transaction.categoryId,
      orElse: () => state.categories.first,
    );

    // ✅ Get currency from transaction
    final currency = Currencies.fromCode(transaction.currency);
    final isIncome = transaction.type == TransactionType.income;
    final accentColor = isIncome
        ? (Theme.of(context).brightness == Brightness.dark
              ? LifeFlowPalette.darkSuccess
              : LifeFlowPalette.lightSuccess)
        : (Theme.of(context).brightness == Brightness.dark
              ? LifeFlowPalette.darkDanger
              : LifeFlowPalette.lightDanger);

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      decoration: BoxDecoration(
        color: LifeFlowScreenTheme.money(context).card,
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
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        leading: Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: accentColor.withOpacity(0.14),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Icon(_getCategoryIcon(category.iconKey), color: accentColor),
        ),
        title: Text(
          category.name,
          style: Theme.of(context).textTheme.labelLarge,
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 4),
            Text(
              '${transaction.date.day}/${transaction.date.month}/${transaction.date.year}',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            if (transaction.note != null) ...[
              const SizedBox(height: 2),
              Text(
                transaction.note!,
                style: Theme.of(context).textTheme.bodySmall,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ],
        ),
        // ✅ UPDATED: Display with transaction's currency
        trailing: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (currency.pngAsset != null)
                  Image.asset(
                    currency.pngAsset!,
                    width: 14,
                    height: 14,
                    color: accentColor,
                    colorBlendMode: BlendMode.srcIn,
                  )
                else
                  Text(
                    currency.symbol,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: accentColor,
                    ),
                  ),
                const SizedBox(width: 4),
                Text(
                  currency.format(transaction.amount, showSymbol: false),
                  style: Theme.of(context).textTheme.labelLarge?.copyWith(
                    color: accentColor,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
            // Show currency code if different from default
            if (transaction.currency != CurrencyService.instance.code) ...[
              const SizedBox(height: 2),
              Text(
                currency.code,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  fontSize: 10,
                  color: accentColor.withOpacity(0.7),
                ),
              ),
            ],
          ],
        ),
        onTap: () => _showTransactionDetails(transaction),
        onLongPress: () => _showDeleteDialog(transaction),
      ),
    );
  }

  void _showDeleteDialog(Transaction transaction) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Transaction'),
        content: const Text(
          'Are you sure you want to delete this transaction?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              ref
                  .read(moneyProvider.notifier)
                  .deleteTransaction(transaction.id);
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

  void _showTransactionDetails(Transaction transaction) {
    final category = _categoryCache[transaction.categoryId];
    final isIncome = transaction.type == TransactionType.income;
    // ✅ Get currency from transaction
    final currency = Currencies.fromCode(transaction.currency);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (context) => DraggableScrollableSheet(
        initialChildSize: 0.5,
        minChildSize: 0.3,
        maxChildSize: 0.8,
        expand: false,
        builder: (context, scrollController) => SingleChildScrollView(
          controller: scrollController,
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header
                Row(
                  children: [
                    Container(
                      width: 52,
                      height: 52,
                      decoration: BoxDecoration(
                        color:
                            (isIncome
                                    ? (Theme.of(context).brightness ==
                                              Brightness.dark
                                          ? LifeFlowPalette.darkSuccess
                                          : LifeFlowPalette.lightSuccess)
                                    : (Theme.of(context).brightness ==
                                              Brightness.dark
                                          ? LifeFlowPalette.darkDanger
                                          : LifeFlowPalette.lightDanger))
                                .withOpacity(0.14),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Icon(
                        category != null
                            ? IconPicker.getIcon(category.iconKey)
                            : (isIncome ? Icons.add : Icons.remove),
                        color: isIncome
                            ? (Theme.of(context).brightness == Brightness.dark
                                  ? LifeFlowPalette.darkSuccess
                                  : LifeFlowPalette.lightSuccess)
                            : (Theme.of(context).brightness == Brightness.dark
                                  ? LifeFlowPalette.darkDanger
                                  : LifeFlowPalette.lightDanger),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        category?.name ?? 'Unknown',
                        style: Theme.of(context).textTheme.headlineSmall
                            ?.copyWith(fontWeight: FontWeight.w700),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),

                // Transaction details - ✅ Show with transaction's currency
                _DetailRow(
                  icon: Icons.attach_money,
                  label: 'Amount',
                  value: currency.format(transaction.amount),
                ),
                _DetailRow(
                  icon: Icons.calendar_today,
                  label: 'Date',
                  value: _formatDate(transaction.date),
                ),
                _DetailRow(
                  icon: isIncome ? Icons.add_circle : Icons.remove_circle,
                  label: 'Type',
                  value: isIncome ? 'Income' : 'Expense',
                ),
                _DetailRow(
                  icon: Icons.business_center,
                  label: 'Scope',
                  value: transaction.scope == TransactionScope.personal
                      ? 'Personal'
                      : 'Business',
                ),
                // ✅ Show currency if different from default
                if (transaction.currency != CurrencyService.instance.code)
                  _DetailRow(
                    icon: Icons.currency_exchange,
                    label: 'Currency',
                    value: '${currency.code} - ${currency.name}',
                  ),
                if (transaction.note != null && transaction.note!.isNotEmpty)
                  _DetailRow(
                    icon: Icons.note,
                    label: 'Note',
                    value: transaction.note!,
                  ),
                const SizedBox(height: 24),

                // Action buttons
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () {
                          HapticFeedback.mediumImpact();
                          Navigator.pop(context);
                          _showDeleteDialog(transaction);
                        },
                        icon: const Icon(Icons.delete),
                        label: const Text('Delete'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () {
                          HapticFeedback.mediumImpact();
                          Navigator.pop(context);
                          _copyTransaction(transaction);
                        },
                        icon: const Icon(Icons.copy),
                        label: const Text('Copy'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.blue,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: () async {
                          HapticFeedback.mediumImpact();
                          Navigator.pop(context);
                          final result = await Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => AddTransactionScreen(
                                transaction: transaction,
                              ),
                            ),
                          );
                          if (result == true) {
                            _loadData();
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

  void _copyTransaction(Transaction transaction) async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => AddTransactionScreen(
          initialType: transaction.type,
          prefilledData: {
            'amount': transaction.amount.toString(),
            'categoryId': transaction.categoryId,
            'scope': transaction.scope,
            'currency': transaction.currency, // ✅ Include currency
            'note': transaction.note != null
                ? '${transaction.note} (Copy)'
                : null,
          },
        ),
      ),
    );

    if (result == true) {
      _loadData();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('✅ Transaction copied successfully'),
          backgroundColor: Theme.of(context).brightness == Brightness.dark
              ? LifeFlowPalette.darkSuccess
              : LifeFlowPalette.lightSuccess,
          duration: const Duration(seconds: 2),
        ),
      );
    }
  }

  IconData _getCategoryIcon(String iconKey) {
    return IconPicker.getIcon(iconKey);
  }

  String _formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year}';
  }

  Widget _buildQuickAdd(MoneyState state, TransactionType type) {
    final recentTransactions = state.recentTransactions
        .where((t) => t.type == type)
        .toList();

    if (recentTransactions.isEmpty) {
      return const SizedBox.shrink();
    }

    final colors = LifeFlowScreenTheme.money(context);
    final isIncome = type == TransactionType.income;
    final accentColor = isIncome
        ? (Theme.of(context).brightness == Brightness.dark
              ? LifeFlowPalette.darkSuccess
              : LifeFlowPalette.lightSuccess)
        : (Theme.of(context).brightness == Brightness.dark
              ? LifeFlowPalette.darkDanger
              : LifeFlowPalette.lightDanger);

    return Container(
      color: colors.body,
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
        decoration: BoxDecoration(
          color: colors.card,
          borderRadius: BorderRadius.circular(LifeFlowTheme.radius),
          border: Border.all(color: Theme.of(context).dividerColor, width: 1),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.bolt, size: 18, color: accentColor),
                const SizedBox(width: 8),
                Text(
                  isIncome ? 'Quick Add Income' : 'Quick Add Expense',
                  style: Theme.of(context).textTheme.labelLarge,
                ),
                const Spacer(),
                Text(
                  'Tap + to repeat',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
            const SizedBox(height: 10),
            SizedBox(
              height: 78,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                itemCount: recentTransactions.length,
                itemBuilder: (context, index) {
                  final transaction = recentTransactions[index];
                  final category = _categoryCache[transaction.categoryId];
                  final itemIsIncome =
                      transaction.type == TransactionType.income;
                  final itemAccent = itemIsIncome
                      ? (Theme.of(context).brightness == Brightness.dark
                            ? LifeFlowPalette.darkSuccess
                            : LifeFlowPalette.lightSuccess)
                      : (Theme.of(context).brightness == Brightness.dark
                            ? LifeFlowPalette.darkDanger
                            : LifeFlowPalette.lightDanger);

                  return Container(
                    width: 108,
                    margin: const EdgeInsets.only(right: 10),
                    child: InkWell(
                      onTap: () {
                        HapticFeedback.lightImpact();
                        _quickAddTransaction(transaction);
                      },
                      borderRadius: BorderRadius.circular(18),
                      child: Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: colors.elevatedCard,
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(
                            color: Theme.of(context).dividerColor,
                            width: 1,
                          ),
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  category != null
                                      ? IconPicker.getIcon(category.iconKey)
                                      : Icons.category,
                                  size: 16,
                                  color: itemAccent,
                                ),
                                const SizedBox(width: 4),
                                Icon(
                                  Icons.add_circle,
                                  size: 16,
                                  color: Theme.of(context).colorScheme.primary,
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            Text(
                              category?.name ?? 'Unknown',
                              style: Theme.of(context).textTheme.labelMedium,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: 2),
                            Text(
                              transaction.amount.toStringAsFixed(0),
                              style: Theme.of(context).textTheme.labelMedium
                                  ?.copyWith(
                                    color: itemAccent,
                                    fontWeight: FontWeight.w700,
                                  ),
                            ),
                          ],
                        ),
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

  void _quickAddTransaction(Transaction template) async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => AddTransactionScreen(
          initialType: template.type,
          prefilledData: {
            'amount': template.amount.toString(),
            'categoryId': template.categoryId,
            'scope': template.scope,
            'currency': template.currency, // ✅ Include currency
            'note': template.note,
          },
        ),
      ),
    );

    if (result == true) {
      _loadData();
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
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            icon,
            size: 20,
            color: Theme.of(context).textTheme.bodySmall?.color,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: Theme.of(context).textTheme.bodySmall),
                const SizedBox(height: 4),
                Text(
                  value,
                  style: Theme.of(
                    context,
                  ).textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.w600),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
