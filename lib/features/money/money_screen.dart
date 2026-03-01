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
    if (transactions.isEmpty) {
      return Center(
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
      );
    }

    return RefreshIndicator(
      onRefresh: _loadData,
      child: ListView.builder(
        padding: const EdgeInsets.all(8),
        itemCount: transactions.length,
        itemBuilder: (context, index) {
          final transaction = transactions[index];
          return _buildTransactionTile(transaction);
        },
      ),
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
        onTap: () async {
          // Edit transaction
          final result = await Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) =>
                  AddTransactionScreen(transaction: transaction),
            ),
          );
          if (result == true) {
            ref.read(moneyProvider.notifier).loadData();
          }
        },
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
}
