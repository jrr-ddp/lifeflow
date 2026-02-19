import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fl_chart/fl_chart.dart';
import 'money_controller.dart';
//import '../../data/models/transaction.dart';
import '../../core/widgets/icon_picker.dart';

class ReportsScreen extends ConsumerWidget {
  const ReportsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(moneyProvider);

    if (state.transactions.isEmpty) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.insert_chart, size: 64, color: Colors.grey),
            SizedBox(height: 16),
            Text('No data to display', style: TextStyle(color: Colors.grey)),
          ],
        ),
      );
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Summary cards
          _buildSummaryCards(state),
          const SizedBox(height: 24),

          // Category breakdown (Pie Chart)
          const Text(
            'Expenses by Category',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 16),
          _buildPieChart(state, context),
          const SizedBox(height: 32),

          // Category list with amounts
          _buildCategoryList(state, context),
        ],
      ),
    );
  }

  Widget _buildSummaryCards(MoneyState state) {
    final balance = state.totalIncome - state.totalExpense;
    final savingsRate = state.totalIncome > 0
        ? (balance / state.totalIncome * 100)
        : 0.0;

    return Row(
      children: [
        Expanded(
          child: Card(
            color: Colors.green.withOpacity(0.1),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  const Icon(Icons.trending_up, color: Colors.green),
                  const SizedBox(height: 8),
                  const Text('Income', style: TextStyle(fontSize: 12)),
                  Text(
                    state.totalIncome.toStringAsFixed(2),
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Colors.green,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Card(
            color: Colors.red.withOpacity(0.1),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  const Icon(Icons.trending_down, color: Colors.red),
                  const SizedBox(height: 8),
                  const Text('Expenses', style: TextStyle(fontSize: 12)),
                  Text(
                    state.totalExpense.toStringAsFixed(2),
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Colors.red,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Card(
            color: Colors.blue.withOpacity(0.1),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  const Icon(Icons.savings, color: Colors.blue),
                  const SizedBox(height: 8),
                  const Text('Savings', style: TextStyle(fontSize: 12)),
                  Text(
                    '${savingsRate.toStringAsFixed(0)}%',
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Colors.blue,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildPieChart(MoneyState state, BuildContext context) {
    final categoryData = _calculateCategoryData(state);

    if (categoryData.isEmpty) {
      return const SizedBox(
        height: 250,
        child: Center(child: Text('No expense data available')),
      );
    }

    return SizedBox(
      height: 250,
      child: PieChart(
        PieChartData(
          sections: categoryData.entries.map((entry) {
            final percentage = (entry.value / state.totalExpense * 100);
            return PieChartSectionData(
              value: entry.value,
              title: '${percentage.toStringAsFixed(0)}%',
              radius: 100,
              color: _getCategoryColor(entry.key),
              titleStyle: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            );
          }).toList(),
          sectionsSpace: 2,
          centerSpaceRadius: 0,
          borderData: FlBorderData(show: false),
        ),
      ),
    );
  }

  Widget _buildCategoryList(MoneyState state, BuildContext context) {
    final categoryData = _calculateCategoryData(state);
    final sortedCategories = categoryData.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Category Breakdown',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 16),
        ...sortedCategories.map((entry) {
          final percentage = (entry.value / state.totalExpense * 100);
          final category = state.categories.firstWhere(
            (c) => c.id == entry.key,
            orElse: () => state.categories.first,
          );

          return Card(
            margin: const EdgeInsets.only(bottom: 8),
            child: ListTile(
              leading: CircleAvatar(
                backgroundColor: _getCategoryColor(entry.key).withOpacity(0.2),
                child: Icon(
                  _getCategoryIcon(category.iconKey),
                  color: _getCategoryColor(entry.key),
                  size: 20,
                ),
              ),
              title: Text(category.name),
              subtitle: Text('${percentage.toStringAsFixed(1)}%'),
              trailing: Text(
                'AED ${entry.value.toStringAsFixed(2)}',
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                ),
              ),
            ),
          );
        }),
      ],
    );
  }

  Map<int, double> _calculateCategoryData(MoneyState state) {
    final Map<int, double> categoryTotals = {};

    for (var transaction in state.expenses) {
      categoryTotals[transaction.categoryId] =
          (categoryTotals[transaction.categoryId] ?? 0) + transaction.amount;
    }

    return categoryTotals;
  }

  Color _getCategoryColor(int categoryId) {
    final colors = [
      Colors.red,
      Colors.blue,
      Colors.green,
      Colors.orange,
      Colors.purple,
      Colors.teal,
      Colors.pink,
      Colors.indigo,
      Colors.amber,
      Colors.cyan,
    ];
    return colors[categoryId % colors.length];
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
