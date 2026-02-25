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

class MoneyScreen extends ConsumerStatefulWidget {
  const MoneyScreen({super.key});

  @override
  ConsumerState<MoneyScreen> createState() => _MoneyScreenState();
}

class _MoneyScreenState extends ConsumerState<MoneyScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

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
          tabs: const [
            Tab(text: 'Expenses', icon: Icon(Icons.remove_circle_outline)),
            Tab(text: 'Income', icon: Icon(Icons.add_circle_outline)),
            Tab(text: 'Reports', icon: Icon(Icons.bar_chart)),
            Tab(text: 'Recurring', icon: Icon(Icons.repeat)),
            // Tab(text: 'Expenses'),
            // Tab(text: 'Income'),
            // Tab(text: 'Reports'),
            // Tab(text: 'Recurring'),
          ],
        ),
      ),
      body: state.isLoading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                // Month summary header
                _buildMonthSummary(state),

                // Tabs content
                Expanded(
                  child: TabBarView(
                    controller: _tabController,
                    children: [
                      _buildTransactionList(state.expenses),
                      _buildTransactionList(state.income),
                      const ReportsScreen(),
                      const RecurringTransactionsTab(),
                    ],
                  ),
                ),
              ],
            ),
      floatingActionButton: FloatingActionButton(
        onPressed: () async {
          // Determine initial type based on current tab
          TransactionType? initialType;
          if (_tabController.index == 0) {
            // Expenses tab
            initialType = TransactionType.expense;
          } else if (_tabController.index == 1) {
            // Income tab
            initialType = TransactionType.income;
          } else if (_tabController.index == 3) {
            // Navigate to add recurring screen
            final result = await Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => const AddRecurringScreen(),
              ),
            );
            if (result == true) {
              // Refresh data
            }
            return;
          }

          final result = await Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) =>
                  AddTransactionScreen(initialType: initialType),
            ),
          );

          if (result == true) {
            // Refresh data after adding
            ref.read(moneyProvider.notifier).loadData();
            ref.read(dashboardProvider.notifier).loadDashboard();
          }
        },
        child: const Icon(Icons.add),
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

  Widget _buildTransactionList(List<Transaction> transactions) {
    if (transactions.isEmpty) {
      return const Center(child: Text('No transactions yet'));
    }

    return RefreshIndicator(
      onRefresh: () => ref.read(moneyProvider.notifier).loadData(),
      child: ListView.builder(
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
