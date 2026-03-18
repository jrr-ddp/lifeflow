import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:lifeflow/services/currency_service.dart';
import 'money_controller.dart';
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
            SizedBox(height: 8),
            Text(
              'Add some transactions to see reports',
              style: TextStyle(color: Colors.grey, fontSize: 12),
            ),
          ],
        ),
      );
    }

    // Check if selected month has any expenses
    final hasExpenses = state.expenses.isNotEmpty;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Summary cards
          _buildSummaryCards(state),
          const SizedBox(height: 24),

          // Expense breakdown section
          if (hasExpenses) ...[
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
          ] else ...[
            // No expenses for this month
            Center(
              child: Column(
                children: [
                  const SizedBox(height: 32),
                  Icon(
                    Icons.pie_chart_outline,
                    size: 64,
                    color: Colors.grey[400],
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'No expenses this month',
                    style: TextStyle(color: Colors.grey[600], fontSize: 16),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Add expenses to see category breakdown',
                    style: TextStyle(color: Colors.grey[500], fontSize: 12),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildSummaryCards(MoneyState state) {
    final balance = state.totalIncome - state.totalExpense;
    final savingsRate = state.totalIncome > 0
        ? (balance / state.totalIncome * 100)
        : 0.0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Monthly Summary',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 12),
        Row(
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
                      const SizedBox(height: 4),
                      Text(
                        CurrencyService.instance.format(
                          state.totalIncome,
                          showSymbol: false,
                        ),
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
                      const SizedBox(height: 4),
                      Text(
                        CurrencyService.instance.format(
                          state.totalExpense,
                          showSymbol: false,
                        ),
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
                      const SizedBox(height: 4),
                      Text(
                        //'${savingsRate.toStringAsFixed(0)}%',
                        '${CurrencyService.instance.format(balance)} (${savingsRate.toStringAsFixed(0)}%)',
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
                  IconPicker.getIcon(category.iconKey),
                  color: _getCategoryColor(entry.key),
                  size: 20,
                ),
              ),
              title: Text(
                category.name,
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
              subtitle: Text('${percentage.toStringAsFixed(1)}%'),
              trailing: Text(
                // 'AED ${entry.value.toStringAsFixed(0)}',
                CurrencyService.instance.format(entry.value),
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
}
