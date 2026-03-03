import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lifeflow/features/dashboard/dashboard_conroller.dart';
import 'package:lifeflow/features/money/recurring_transactions_tab.dart';
import 'package:lifeflow/features/recurring/add_recurring_screen.dart';
import 'money_controller.dart';
import 'add_transaction_screen.dart';
import '../../data/models/transaction.dart';
//import 'package:fl_chart/fl_chart.dart';
import 'reports_screen.dart';
import '../../core/widgets/icon_picker.dart';
import '../../data/repositories/category_repository.dart';
import '../../data/models/category.dart';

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

    // Load data on init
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

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(moneyProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Money'),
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
                // ✅ Month Header - FIXED: Only show on first 3 tabs, stays fixed
                AnimatedBuilder(
                  animation: _tabController,
                  builder: (context, child) {
                    // Show month header on Expenses, Income, Reports tabs only
                    if (_tabController.index < 3) {
                      return _buildMonthHeader(state);
                    }
                    return const SizedBox.shrink();
                  },
                ),

                // ✅ Month Summary - FIXED: Only show on Expenses and Income tabs
                AnimatedBuilder(
                  animation: _tabController,
                  builder: (context, child) {
                    // Show summary on Expenses and Income tabs only
                    if (_tabController.index < 2) {
                      return _buildMonthSummary(state);
                    }
                    return const SizedBox.shrink();
                  },
                ),

                // ✅ Tab Content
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

  // NEW: Month Header with Navigation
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

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      color: Theme.of(context).colorScheme.surfaceContainerHighest,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          IconButton(
            icon: const Icon(Icons.chevron_left),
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
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          IconButton(
            icon: const Icon(Icons.chevron_right),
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
    return Container(
      padding: const EdgeInsets.all(16),
      color: Theme.of(context).colorScheme.surfaceContainerHighest,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _buildSummaryItem('Income', state.totalIncome, Colors.green),
          _buildSummaryItem('Expense', state.totalExpense, Colors.red),
          _buildSummaryItem(
            'Balance',
            state.totalIncome - state.totalExpense,
            Colors.blue,
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryItem(String label, double amount, Color color) {
    return Column(
      children: [
        Text(label, style: const TextStyle(fontSize: 12)),
        const SizedBox(height: 4),
        Text(
          amount.toStringAsFixed(2),
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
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
        // ✅ Quick Add Section (show on BOTH Expenses AND Income tabs)
        _buildQuickAdd(state, type), // Pass the type
        // Transaction List or Empty State
        Expanded(
          child: transactions.isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        type == TransactionType.expense
                            ? Icons.remove_circle_outline
                            : Icons.add_circle_outline,
                        size: 64,
                        color: Colors.grey,
                      ),
                      const SizedBox(height: 16),
                      Text(
                        type == TransactionType.expense
                            ? 'No expenses this month'
                            : 'No income this month',
                        style: const TextStyle(color: Colors.grey),
                      ),
                    ],
                  ),
                )
              : RefreshIndicator(
                  onRefresh: _loadData,
                  child: ListView.builder(
                    padding: const EdgeInsets.all(8),
                    itemCount: transactions.length,
                    itemBuilder: (context, index) {
                      final transaction = transactions[index];
                      return _buildTransactionTile(transaction);
                    },
                  ),
                ),
        ),
      ],
    );
  }

  Widget _buildTransactionTile(Transaction transaction) {
    final state = ref.watch(moneyProvider);
    final category = state.categories.firstWhere(
      (c) => c.id == transaction.categoryId,
      orElse: () => state.categories.first,
    );

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: transaction.type == TransactionType.income
              ? Colors.green.withOpacity(0.2)
              : Colors.red.withOpacity(0.2),
          child: Icon(
            _getCategoryIcon(category.iconKey),
            color: transaction.type == TransactionType.income
                ? Colors.green
                : Colors.red,
          ),
        ),
        title: Text(category.name),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${transaction.date.day}/${transaction.date.month}/${transaction.date.year}',
            ),
            if (transaction.note != null) Text(transaction.note!),
          ],
        ),
        trailing: Text(
          '${transaction.currency} ${transaction.amount.toStringAsFixed(2)}',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: transaction.type == TransactionType.income
                ? Colors.green
                : Colors.red,
          ),
        ),
        // CHANGED: Show details modal instead of edit
        onTap: () => _showTransactionDetails(transaction),
        // Keep long press for quick delete
        onLongPress: () {
          _showDeleteDialog(transaction);
        },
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
            child: const Text('Delete', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }

  void _showTransactionDetails(Transaction transaction) {
    final category = _categoryCache[transaction.categoryId];
    final isIncome = transaction.type == TransactionType.income;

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
                // Header with icon and category name
                Row(
                  children: [
                    CircleAvatar(
                      backgroundColor: isIncome
                          ? Colors.green.withOpacity(0.2)
                          : Colors.red.withOpacity(0.2),
                      child: Icon(
                        category != null
                            ? IconPicker.getIcon(category.iconKey)
                            : (isIncome ? Icons.add : Icons.remove),
                        color: isIncome ? Colors.green : Colors.red,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        category?.name ?? 'Unknown',
                        style: const TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),

                // Transaction details
                _DetailRow(
                  icon: Icons.attach_money,
                  label: 'Amount',
                  value:
                      '${transaction.currency} ${transaction.amount.toStringAsFixed(2)}',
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
                if (transaction.note != null && transaction.note!.isNotEmpty)
                  _DetailRow(
                    icon: Icons.note,
                    label: 'Note',
                    value: transaction.note!,
                  ),
                const SizedBox(height: 24),

                // ✅ THREE BUTTON ROW: Delete, Copy, Edit
                Row(
                  children: [
                    // Delete Button
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () {
                          Navigator.pop(context);
                          _showDeleteDialog(transaction);
                        },
                        icon: const Icon(Icons.delete),
                        label: const Text('Delete'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.red,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),

                    // ✅ Copy Button
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () {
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

                    // Edit Button
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: () async {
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

  // NEW: Copy Transaction Method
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
        const SnackBar(
          content: Text('✅ Transaction copied successfully'),
          backgroundColor: Colors.green,
          duration: Duration(seconds: 2),
        ),
      );
    }
  }

  IconData _getCategoryIcon(String iconKey) {
    return IconPicker.getIcon(iconKey);
  }

  // IconData _getCategoryIcon(String? iconKey) {
  //   final iconMap = {
  //     'restaurant': Icons.restaurant,
  //     'directions_car': Icons.directions_car,
  //     'shopping_cart': Icons.shopping_cart,
  //     'movie': Icons.movie,
  //     'local_hospital': Icons.local_hospital,
  //     'account_balance_wallet': Icons.account_balance_wallet,
  //   };
  //   return iconMap[iconKey] ?? Icons.category;
  // }

  //  Format date helper
  String _formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year}';
  }

  // NEW: Quick Add Section
  Widget _buildQuickAdd(MoneyState state, TransactionType type) {
    // Filter recent transactions by type
    final recentTransactions = state.recentTransactions
        .where((t) => t.type == type)
        .toList();
    if (recentTransactions.isEmpty) {
      return const SizedBox.shrink();
    }

    return Container(
      color: Theme.of(context).colorScheme.surfaceContainerHighest,
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.bolt, size: 18, color: Colors.orange),
              const SizedBox(width: 8),
              Text(
                type == TransactionType.expense
                    ? 'Quick Add Expense'
                    : 'Quick Add Income',
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const Spacer(),
              Text(
                'Tap + to repeat',
                style: TextStyle(fontSize: 11, color: Colors.grey[600]),
              ),
            ],
          ),
          const SizedBox(height: 8),
          SizedBox(
            height: 70,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              itemCount: recentTransactions.length,
              itemBuilder: (context, index) {
                final transaction = recentTransactions[index];
                final category = _categoryCache[transaction.categoryId];
                final isIncome = transaction.type == TransactionType.income;

                return Container(
                  width: 100,
                  margin: const EdgeInsets.only(right: 8),
                  child: Card(
                    margin: EdgeInsets.zero,
                    child: InkWell(
                      onTap: () => _quickAddTransaction(transaction),
                      borderRadius: BorderRadius.circular(12),
                      child: Padding(
                        padding: const EdgeInsets.all(8),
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
                                  color: isIncome ? Colors.green : Colors.red,
                                ),
                                const SizedBox(width: 4),
                                const Icon(
                                  Icons.add_circle,
                                  size: 16,
                                  color: Colors.blue,
                                ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text(
                              category?.name ?? 'Unknown',
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              textAlign: TextAlign.center,
                            ),
                            Text(
                              '${transaction.amount.toStringAsFixed(0)}',
                              style: TextStyle(
                                fontSize: 10,
                                color: isIncome ? Colors.green : Colors.red,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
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

  // NEW: Quick Add Transaction Handler
  void _quickAddTransaction(Transaction template) async {
    // Open add screen with pre-filled data
    final result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => AddTransactionScreen(
          initialType: template.type,
          prefilledData: {
            'amount': template.amount.toString(),
            'categoryId': template.categoryId,
            'scope': template.scope,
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

// Detail Row Widget (outside _MoneyScreenState class)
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
