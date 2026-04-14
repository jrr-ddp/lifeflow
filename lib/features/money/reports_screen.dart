import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:lifeflow/services/currency_service.dart';
import 'package:lifeflow/data/models/currency_model.dart';
import 'package:lifeflow/app/theme/lifeflow_theme.dart';
import 'money_controller.dart';
import '../../core/widgets/icon_picker.dart';

class ReportsScreen extends ConsumerStatefulWidget {
  const ReportsScreen({super.key});

  @override
  ConsumerState<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends ConsumerState<ReportsScreen> {
  String? _selectedCurrency;

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(moneyProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    // ✅ CRITICAL FIX: Get transactions for CURRENT MONTH only
    final currentMonthTransactions = _getCurrentMonthTransactions(state);

    if (currentMonthTransactions.isEmpty) {
      // ✅ Reset selected currency when month has no transactions
      _selectedCurrency = null;

      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.insert_chart,
              size: 64,
              color: Theme.of(context).colorScheme.secondary.withValues(alpha: 0.3),
            ),
            const SizedBox(height: 16),
            Text(
              'No data to display',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                color: Theme.of(context).textTheme.bodySmall?.color,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Add some transactions to see reports',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      );
    }

    // ✅ Get currencies from CURRENT MONTH ONLY
    final allCurrencies = _getAvailableCurrencies(currentMonthTransactions);

    // ✅ Validate and auto-reset selected currency
    if (_selectedCurrency == null ||
        !allCurrencies.contains(_selectedCurrency)) {
      final defaultCurrency = CurrencyService.instance.code;
      if (allCurrencies.contains(defaultCurrency)) {
        _selectedCurrency = defaultCurrency;
      } else if (allCurrencies.isNotEmpty) {
        _selectedCurrency = allCurrencies.first;
      } else {
        _selectedCurrency = defaultCurrency;
      }
    }

    final selectedCurrency = _selectedCurrency!;
    final currency = Currencies.fromCode(selectedCurrency);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ✅ CURRENCY FILTER (only show if multiple currencies in current month)
          if (allCurrencies.length > 1) ...[
            _buildCurrencyFilter(allCurrencies, selectedCurrency, isDark),
            const SizedBox(height: 24),
          ],

          // Summary cards
          _buildSummaryCards(
            currentMonthTransactions,
            context,
            isDark,
            selectedCurrency,
          ),
          const SizedBox(height: 24),

          // Expense breakdown
          if (_hasExpensesInCurrency(
            currentMonthTransactions,
            selectedCurrency,
          )) ...[
            Text(
              'Expenses by Category',
              style: Theme.of(
                context,
              ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            _buildPieChart(
              currentMonthTransactions,
              state,
              context,
              selectedCurrency,
            ),
            const SizedBox(height: 32),
            _buildCategoryList(
              currentMonthTransactions,
              state,
              context,
              isDark,
              selectedCurrency,
            ),
          ] else ...[
            Center(
              child: Column(
                children: [
                  const SizedBox(height: 32),
                  Icon(
                    Icons.pie_chart_outline,
                    size: 64,
                    color: Theme.of(
                      context,
                    ).colorScheme.secondary.withValues(alpha: 0.3),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'No expenses in ${currency.code}',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      color: Theme.of(context).textTheme.bodySmall?.color,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Add expenses to see category breakdown',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  // ✅ NEW: Get transactions for current selected month ONLY
  List<dynamic> _getCurrentMonthTransactions(MoneyState state) {
    final selectedMonth = state.selectedMonth;
    final startOfMonth = DateTime(selectedMonth.year, selectedMonth.month, 1);
    final endOfMonth = DateTime(selectedMonth.year, selectedMonth.month + 1, 0);

    return state.transactions.where((transaction) {
      final date = transaction.date;
      return date.isAfter(startOfMonth.subtract(const Duration(days: 1))) &&
          date.isBefore(endOfMonth.add(const Duration(days: 1)));
    }).toList();
  }

  // ✅ FIXED: Get currencies from current month's transactions only
  List<String> _getAvailableCurrencies(List<dynamic> transactions) {
    final currencies = <String>{};

    // Add currencies from current month's transactions
    for (var transaction in transactions) {
      currencies.add(transaction.currency);
    }

    // Convert to list and sort (default currency first)
    final defaultCurrency = CurrencyService.instance.code;
    final currencyList = currencies.toList();
    currencyList.sort((a, b) {
      if (a == defaultCurrency) return -1;
      if (b == defaultCurrency) return 1;
      return a.compareTo(b);
    });

    return currencyList;
  }

  // CURRENCY FILTER
  Widget _buildCurrencyFilter(
    List<String> currencies,
    String selectedCurrency,
    bool isDark,
  ) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF182537) : Colors.white,
        borderRadius: BorderRadius.circular(LifeFlowTheme.radius),
        border: Border.all(color: Theme.of(context).dividerColor),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.12 : 0.03),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          Icon(
            Icons.currency_exchange,
            color: Theme.of(context).colorScheme.primary,
          ),
          const SizedBox(width: 12),
          Text(
            'Currency:',
            style: Theme.of(
              context,
            ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.3),
                ),
              ),
              child: DropdownButtonHideUnderline(
                child: DropdownButton<String>(
                  value: selectedCurrency,
                  isExpanded: true,
                  icon: Icon(
                    Icons.arrow_drop_down,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                  items: currencies.map((currencyCode) {
                    final curr = Currencies.fromCode(currencyCode);
                    final isDefault =
                        currencyCode == CurrencyService.instance.code;

                    return DropdownMenuItem(
                      value: currencyCode,
                      child: Row(
                        children: [
                          // Currency icon/symbol
                          SizedBox(
                            width: 24,
                            child: curr.pngAsset != null
                                ? Image.asset(
                                    curr.pngAsset!,
                                    width: 18,
                                    height: 18,
                                    color: Theme.of(
                                      context,
                                    ).colorScheme.primary,
                                    colorBlendMode: BlendMode.srcIn,
                                  )
                                : Text(
                                    curr.symbol,
                                    style: TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                      color: Theme.of(
                                        context,
                                      ).colorScheme.primary,
                                    ),
                                  ),
                          ),
                          const SizedBox(width: 8),

                          // Currency name and code
                          Expanded(
                            child: Text(
                              '${curr.code} · ${curr.name}',
                              style: const TextStyle(
                                fontWeight: FontWeight.w500,
                                fontSize: 13,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),

                          // Default badge
                          if (isDefault) ...[
                            const SizedBox(width: 4),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: Theme.of(
                                  context,
                                ).colorScheme.primary.withValues(alpha: 0.15),
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: Text(
                                'Default',
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w600,
                                  color: Theme.of(context).colorScheme.primary,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    );
                  }).toList(),
                  onChanged: (value) {
                    if (value != null) {
                      HapticFeedback.lightImpact();
                      setState(() {
                        _selectedCurrency = value;
                      });
                    }
                  },
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  bool _hasExpensesInCurrency(List<dynamic> transactions, String currencyCode) {
    return transactions.any(
      (t) =>
          t.currency == currencyCode && t.type.toString().contains('expense'),
    );
  }

  // ✅ FIXED: Calculate from current month transactions only
  Widget _buildSummaryCards(
    List<dynamic> transactions,
    BuildContext context,
    bool isDark,
    String currencyCode,
  ) {
    final currency = Currencies.fromCode(currencyCode);

    // Calculate totals from current month transactions
    double income = 0;
    double expense = 0;

    for (var transaction in transactions) {
      if (transaction.currency == currencyCode) {
        if (transaction.type.toString().contains('income')) {
          income += transaction.amount;
        } else if (transaction.type.toString().contains('expense')) {
          expense += transaction.amount;
        }
      }
    }

    final balance = income - expense;
    final savingsRate = income > 0 ? (balance / income * 100) : 0.0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Monthly Summary',
          style: Theme.of(
            context,
          ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            // Income
            Expanded(
              child: _buildCompactCard(
                context: context,
                isDark: isDark,
                currency: currency,
                label: 'Income',
                amount: income,
                icon: Icons.trending_up,
                color: isDark
                    ? LifeFlowPalette.darkSuccess
                    : LifeFlowPalette.lightSuccess,
              ),
            ),
            const SizedBox(width: 8),

            // Expense
            Expanded(
              child: _buildCompactCard(
                context: context,
                isDark: isDark,
                currency: currency,
                label: 'Expense',
                amount: expense,
                icon: Icons.trending_down,
                color: isDark
                    ? LifeFlowPalette.darkDanger
                    : LifeFlowPalette.lightDanger,
              ),
            ),
            const SizedBox(width: 8),

            // Balance
            Expanded(
              child: _buildCompactCard(
                context: context,
                isDark: isDark,
                currency: currency,
                label: 'Balance',
                amount: balance,
                icon: Icons.savings,
                color: isDark
                    ? LifeFlowPalette.darkPrimary
                    : LifeFlowPalette.lightPrimary,
                subtitle: '${savingsRate.toStringAsFixed(0)}%',
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildCompactCard({
    required BuildContext context,
    required bool isDark,
    required Currency currency,
    required String label,
    required double amount,
    required IconData icon,
    required Color color,
    String? subtitle,
  }) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(LifeFlowTheme.radius),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 24),
          const SizedBox(height: 8),
          Text(label, style: Theme.of(context).textTheme.bodySmall),
          const SizedBox(height: 4),

          // Amount with currency symbol
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (currency.pngAsset != null)
                  Image.asset(
                    currency.pngAsset!,
                    width: 12,
                    height: 12,
                    color: color,
                    colorBlendMode: BlendMode.srcIn,
                  )
                else
                  Text(
                    currency.symbol,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: color,
                    ),
                  ),
                const SizedBox(width: 4),
                Text(
                  currency.format(amount, showSymbol: false),
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: color,
                  ),
                ),
              ],
            ),
          ),

          if (subtitle != null) ...[
            const SizedBox(height: 2),
            Text(
              subtitle,
              style: TextStyle(fontSize: 11, color: color.withValues(alpha: 0.8)),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildPieChart(
    List<dynamic> transactions,
    MoneyState state,
    BuildContext context,
    String currencyCode,
  ) {
    final categoryData = _calculateCategoryData(transactions, currencyCode);

    if (categoryData.isEmpty) {
      return const SizedBox.shrink();
    }

    // Calculate total from current month
    final totalExpense = categoryData.values.fold<double>(
      0,
      (sum, val) => sum + val,
    );

    if (totalExpense == 0) {
      return const SizedBox.shrink();
    }

    return SizedBox(
      height: 250,
      child: PieChart(
        PieChartData(
          sections: categoryData.entries.map((entry) {
            final percentage = (entry.value / totalExpense * 100);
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

  Widget _buildCategoryList(
    List<dynamic> transactions,
    MoneyState state,
    BuildContext context,
    bool isDark,
    String currencyCode,
  ) {
    final categoryData = _calculateCategoryData(transactions, currencyCode);
    final sortedCategories = categoryData.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    final currency = Currencies.fromCode(currencyCode);
    final totalExpense = categoryData.values.fold<double>(
      0,
      (sum, val) => sum + val,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Category Breakdown',
          style: Theme.of(
            context,
          ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 16),
        ...sortedCategories.map((entry) {
          final percentage = totalExpense > 0
              ? (entry.value / totalExpense * 100)
              : 0.0;
          final category = state.categories.firstWhere(
            (c) => c.id == entry.key,
            orElse: () => state.categories.first,
          );

          return Container(
            margin: const EdgeInsets.only(bottom: 8),
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF182537) : Colors.white,
              borderRadius: BorderRadius.circular(LifeFlowTheme.radius),
              border: Border.all(color: Theme.of(context).dividerColor),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: isDark ? 0.12 : 0.03),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: ListTile(
              leading: Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: _getCategoryColor(entry.key).withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  IconPicker.getIcon(category.iconKey),
                  color: _getCategoryColor(entry.key),
                  size: 22,
                ),
              ),
              title: Text(
                category.name,
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
              subtitle: Text('${percentage.toStringAsFixed(1)}%'),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (currency.pngAsset != null)
                    Image.asset(
                      currency.pngAsset!,
                      width: 14,
                      height: 14,
                      color: _getCategoryColor(entry.key),
                      colorBlendMode: BlendMode.srcIn,
                    )
                  else
                    Text(
                      currency.symbol,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: _getCategoryColor(entry.key),
                      ),
                    ),
                  const SizedBox(width: 4),
                  Text(
                    currency.format(entry.value, showSymbol: false),
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                      color: _getCategoryColor(entry.key),
                    ),
                  ),
                ],
              ),
            ),
          );
        }),
      ],
    );
  }

  Map<int, double> _calculateCategoryData(
    List<dynamic> transactions,
    String currencyCode,
  ) {
    final Map<int, double> categoryTotals = {};

    for (var transaction in transactions) {
      if (transaction.currency == currencyCode &&
          transaction.type.toString().contains('expense')) {
        categoryTotals[transaction.categoryId] =
            (categoryTotals[transaction.categoryId] ?? 0) + transaction.amount;
      }
    }

    return categoryTotals;
  }

  Color _getCategoryColor(int categoryId) {
    final colors = [
      LifeFlowPalette.lightDanger,
      LifeFlowPalette.lightPrimary,
      LifeFlowPalette.lightSuccess,
      LifeFlowPalette.lightWarning,
      LifeFlowPalette.lightPurple,
      const Color(0xFF00BCD4),
      const Color(0xFFE91E63),
      const Color(0xFF3F51B5),
      const Color(0xFFFFC107),
      const Color(0xFF00BCD4),
    ];
    return colors[categoryId % colors.length];
  }
}
