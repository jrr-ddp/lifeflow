import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';
import 'package:lifeflow/services/currency_service.dart';

/// 📊 ENHANCED MONTHLY COMPARISON CHART
/// With Year, Range, Personal/Business, and Income/Expense filters
///
/// Features:
/// - Year selector (2024, 2025, 2026, etc.)
/// - Month range (1, 3, 6, 12 months)
/// - Personal/Business/All filter
/// - Income/Expense/Both toggle
/// - Responsive and beautiful UI

class EnhancedMonthlyComparisonChart extends StatefulWidget {
  final List<MonthlyComparisonData> allData;
  final DateTime selectedMonth; // From dashboard month selector
  final Function(MonthlyComparisonData)? onBarTap;

  const EnhancedMonthlyComparisonChart({
    super.key,
    required this.allData,
    required this.selectedMonth, // NEW: Selected month from dashboard
    this.onBarTap,
  });

  @override
  State<EnhancedMonthlyComparisonChart> createState() =>
      _EnhancedMonthlyComparisonChartState();
}

class _EnhancedMonthlyComparisonChartState
    extends State<EnhancedMonthlyComparisonChart> {
  int touchedGroupIndex = -1;

  // Filter states
  late int selectedYear;
  int monthRange = 3; // DEFAULT: 3 months (current selected month only)
  String typeFilter = 'All'; // All, Personal, Business
  String dataFilter = 'Both'; // Income, Expense, Both

  late List<int> availableYears;

  @override
  void initState() {
    super.initState();
    selectedYear = widget.selectedMonth.year;
    availableYears = _getAvailableYears();
  }

  @override
  void didUpdateWidget(EnhancedMonthlyComparisonChart oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Update year when selected month changes from dashboard
    if (oldWidget.selectedMonth != widget.selectedMonth) {
      setState(() {
        selectedYear = widget.selectedMonth.year;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final incomeColor = isDark
        ? const Color(0xFF2DB88D)
        : const Color(0xFF5E8F78);
    final expenseColor = isDark
        ? const Color(0xFFE85555)
        : const Color(0xFFB86C6C);
    final textColor = isDark ? Colors.white : Colors.black87;
    final gridColor = isDark ? Colors.white24 : Colors.black12;

    // Get filtered data
    final filteredData = _getFilteredData();
    final maxY = _getMaxY(filteredData);

    // CORRECT: Only check if we have actual data (no fallback)
    final hasData =
        filteredData.isNotEmpty &&
        filteredData.any(
          (d) =>
              (dataFilter != 'Expense' ? d.income > 0 : false) ||
              (dataFilter != 'Income' ? d.expense > 0 : false),
        );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Header
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
          child: Text(
            'Monthly Comparison',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w600,
              color: textColor,
            ),
          ),
        ),

        // Filter row
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              // Year filter
              _buildFilterDropdown(
                context,
                value: selectedYear.toString(),
                items: availableYears.map((y) => y.toString()).toList(),
                onChanged: (value) {
                  setState(() {
                    selectedYear = int.parse(value!);
                  });
                },
                isDark: isDark,
              ),

              // Month range filter (1, 3, 6, 12)
              _buildFilterDropdown(
                context,
                value: '$monthRange month${monthRange > 1 ? 's' : ''}',
                items: ['1 month', '3 months', '6 months', '12 months'],
                onChanged: (value) {
                  setState(() {
                    monthRange = int.parse(value!.split(' ')[0]);
                    print(
                      '📊 Month range changed to: $monthRange month(s) ending at ${widget.selectedMonth.month}/${widget.selectedMonth.year}',
                    );
                  });
                },
                isDark: isDark,
              ),

              // Personal/Business filter
              _buildFilterDropdown(
                context,
                value: typeFilter,
                items: ['All', 'Personal', 'Business'],
                onChanged: (value) {
                  setState(() {
                    typeFilter = value!;
                    print(
                      '📊 Type filter changed to: $typeFilter (will filter by SCOPE field)',
                    );
                  });
                },
                isDark: isDark,
              ),

              // Income/Expense filter
              _buildFilterDropdown(
                context,
                value: dataFilter,
                items: ['Both', 'Income', 'Expense'],
                onChanged: (value) {
                  setState(() {
                    dataFilter = value!;
                    print('📊 Data filter changed to: $dataFilter');
                  });
                },
                isDark: isDark,
              ),
            ],
          ),
        ),

        const SizedBox(height: 12),

        // Legend
        if (hasData)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (dataFilter != 'Expense')
                  _buildLegendItem('Income', incomeColor),
                if (dataFilter == 'Both') const SizedBox(width: 24),
                if (dataFilter != 'Income')
                  _buildLegendItem('Expense', expenseColor),
              ],
            ),
          ),

        // Chart or empty state
        if (!hasData)
          Container(
            height: 280,
            alignment: Alignment.center,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.bar_chart, size: 48, color: Colors.grey[400]),
                const SizedBox(height: 12),
                Text(
                  _getEmptyStateMessage(),
                  style: TextStyle(color: Colors.grey[600], fontSize: 14),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          )
        else
          SizedBox(
            height: 280,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: BarChart(
                BarChartData(
                  alignment: BarChartAlignment.spaceAround,
                  maxY: maxY,
                  minY: 0,
                  barTouchData: BarTouchData(
                    enabled: true,
                    touchCallback: (FlTouchEvent event, barTouchResponse) {
                      setState(() {
                        if (!event.isInterestedForInteractions ||
                            barTouchResponse == null ||
                            barTouchResponse.spot == null) {
                          touchedGroupIndex = -1;
                          return;
                        }
                        touchedGroupIndex =
                            barTouchResponse.spot!.touchedBarGroupIndex;

                        if (event is FlTapUpEvent) {
                          final monthData = filteredData[touchedGroupIndex];
                          widget.onBarTap?.call(monthData);
                        }
                      });
                    },
                    touchTooltipData: BarTouchTooltipData(
                      getTooltipColor: (group) =>
                          isDark ? const Color(0xFF182537) : Colors.white,
                      tooltipRoundedRadius: 8,
                      tooltipPadding: const EdgeInsets.all(8),
                      tooltipMargin: 8,
                      getTooltipItem: (group, groupIndex, rod, rodIndex) {
                        final monthData = filteredData[groupIndex];
                        final isIncome =
                            rodIndex == 0 && dataFilter != 'Expense';
                        final value = isIncome
                            ? monthData.income
                            : monthData.expense;
                        final label = isIncome ? 'Income' : 'Expense';

                        return BarTooltipItem(
                          '$label\n',
                          TextStyle(
                            color: textColor,
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                          ),
                          children: [
                            TextSpan(
                              text: _formatCurrency(value),
                              style: TextStyle(
                                color: isIncome ? incomeColor : expenseColor,
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        );
                      },
                    ),
                  ),
                  titlesData: FlTitlesData(
                    show: true,
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        getTitlesWidget: (value, meta) {
                          final index = value.toInt();
                          if (index < 0 || index >= filteredData.length) {
                            return const SizedBox();
                          }
                          final monthData = filteredData[index];
                          return Padding(
                            padding: const EdgeInsets.only(top: 8),
                            child: Text(
                              monthData.monthShort,
                              style: TextStyle(
                                color: textColor.withOpacity(0.7),
                                fontSize: 11,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          );
                        },
                        reservedSize: 28,
                      ),
                    ),
                    leftTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 45,
                        getTitlesWidget: (value, meta) {
                          return Text(
                            _formatShortCurrency(value),
                            style: TextStyle(
                              color: textColor.withOpacity(0.6),
                              fontSize: 10,
                            ),
                          );
                        },
                      ),
                    ),
                    topTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false),
                    ),
                    rightTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false),
                    ),
                  ),
                  gridData: FlGridData(
                    show: true,
                    drawVerticalLine: false,
                    horizontalInterval: maxY > 0 ? maxY / 5 : 1,
                    getDrawingHorizontalLine: (value) {
                      return FlLine(
                        color: gridColor,
                        strokeWidth: 1,
                        dashArray: [5, 5],
                      );
                    },
                  ),
                  borderData: FlBorderData(
                    show: true,
                    border: Border(
                      bottom: BorderSide(color: gridColor, width: 1),
                      left: BorderSide(color: gridColor, width: 1),
                    ),
                  ),
                  barGroups: filteredData.asMap().entries.map((entry) {
                    final index = entry.key;
                    final data = entry.value;
                    final isTouched = index == touchedGroupIndex;

                    List<BarChartRodData> rods = [];

                    if (dataFilter != 'Expense') {
                      rods.add(
                        BarChartRodData(
                          toY: data.income,
                          color: incomeColor,
                          width: isTouched ? 16 : 14,
                          borderRadius: const BorderRadius.vertical(
                            top: Radius.circular(4),
                          ),
                        ),
                      );
                    }

                    if (dataFilter != 'Income') {
                      rods.add(
                        BarChartRodData(
                          toY: data.expense,
                          color: expenseColor,
                          width: isTouched ? 16 : 14,
                          borderRadius: const BorderRadius.vertical(
                            top: Radius.circular(4),
                          ),
                        ),
                      );
                    }

                    return BarChartGroupData(
                      x: index,
                      barRods: rods,
                      barsSpace: 4,
                    );
                  }).toList(),
                ),
                swapAnimationDuration: const Duration(milliseconds: 250),
                swapAnimationCurve: Curves.easeInOut,
              ),
            ),
          ),

        // Summary
        if (hasData)
          _buildSummary(filteredData, incomeColor, expenseColor, textColor),
      ],
    );
  }

  String _getEmptyStateMessage() {
    if (typeFilter == 'Personal') {
      return 'No Personal transactions\nfor selected period';
    } else if (typeFilter == 'Business') {
      return 'No Business transactions\nfor selected period';
    } else {
      return 'No data for selected filters';
    }
  }

  Widget _buildFilterDropdown(
    BuildContext context, {
    required String value,
    required List<String> items,
    required ValueChanged<String?> onChanged,
    required bool isDark,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF182537) : Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: isDark ? Colors.white24 : Colors.black12),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: value,
          isDense: true,
          style: TextStyle(
            fontSize: 12,
            color: isDark ? Colors.white : Colors.black87,
            fontWeight: FontWeight.w500,
          ),
          dropdownColor: isDark ? const Color(0xFF182537) : Colors.white,
          items: items.map((String item) {
            return DropdownMenuItem<String>(value: item, child: Text(item));
          }).toList(),
          onChanged: onChanged,
        ),
      ),
    );
  }

  Widget _buildLegendItem(String label, Color color) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 14,
          height: 14,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(3),
          ),
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w500,
            color: Theme.of(context).brightness == Brightness.dark
                ? Colors.white70
                : Colors.black87,
          ),
        ),
      ],
    );
  }

  Widget _buildSummary(
    List<MonthlyComparisonData> data,
    Color incomeColor,
    Color expenseColor,
    Color textColor,
  ) {
    final totalIncome = data.fold<double>(
      0.0,
      (sum, item) => sum + item.income,
    );
    final totalExpense = data.fold<double>(
      0.0,
      (sum, item) => sum + item.expense,
    );
    final netSavings = totalIncome - totalExpense;

    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Theme.of(context).brightness == Brightness.dark
            ? const Color(0xFF182537)
            : const Color(0xFFF8F7F4),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          if (dataFilter != 'Expense')
            Expanded(
              child: _buildSummaryItem(
                'Total Income',
                _formatCurrency(totalIncome),
                incomeColor,
              ),
            ),
          if (dataFilter == 'Both') const SizedBox(width: 12),
          if (dataFilter != 'Income')
            Expanded(
              child: _buildSummaryItem(
                'Total Expense',
                _formatCurrency(totalExpense),
                expenseColor,
              ),
            ),
          if (dataFilter == 'Both') ...[
            const SizedBox(width: 12),
            Expanded(
              child: _buildSummaryItem(
                'Net Savings',
                _formatCurrency(netSavings),
                netSavings >= 0 ? incomeColor : expenseColor,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildSummaryItem(String label, String value, Color color) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 11,
            color: Theme.of(context).brightness == Brightness.dark
                ? Colors.white60
                : Colors.black54,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
      ],
    );
  }

  List<int> _getAvailableYears() {
    final currentYear = DateTime.now().year;

    if (widget.allData.isEmpty) {
      return [currentYear, currentYear - 1, currentYear - 2];
    }

    final yearsFromData = widget.allData.map((d) => d.month.year).toSet();
    final allYears = {
      ...yearsFromData,
      currentYear,
      currentYear - 1,
      currentYear - 2,
    };

    return allYears.toList()..sort((a, b) => b.compareTo(a));
  }

  // FIX #1: Month range based on SELECTED MONTH (not "last X months from today")
  List<MonthlyComparisonData> _getFilteredData() {
    // Use the selected month from dashboard as END month
    final endMonth = DateTime(
      widget.selectedMonth.year,
      widget.selectedMonth.month,
      1,
    );

    // Calculate START month by going back (monthRange - 1) months
    final startMonth = DateTime(
      endMonth.year,
      endMonth.month - monthRange + 1,
      1,
    );

    print(
      '📊 Filtering: ${monthRange}mo ending at ${endMonth.month}/${endMonth.year}',
    );
    print(
      '   Date range: ${startMonth.month}/${startMonth.year} to ${endMonth.month}/${endMonth.year}',
    );

    // Filter by date range
    var filtered = widget.allData.where((data) {
      final isInRange =
          !data.month.isBefore(startMonth) && !data.month.isAfter(endMonth);
      return isInRange;
    }).toList();

    print('   Found ${filtered.length} months in range');

    // Sort by date
    filtered.sort((a, b) => a.month.compareTo(b.month));

    // FIX #2: Filter by ACTUAL scope field (no fallback!)
    if (typeFilter != 'All') {
      filtered = filtered.map((data) {
        if (typeFilter == 'Personal') {
          // ONLY use actual personal data (from scope field)
          return MonthlyComparisonData(
            month: data.month,
            income: data.personalIncome,
            expense: data.personalExpense,
            personalIncome: data.personalIncome,
            personalExpense: data.personalExpense,
            businessIncome: 0,
            businessExpense: 0,
          );
        } else {
          // ONLY use actual business data (from scope field)
          return MonthlyComparisonData(
            month: data.month,
            income: data.businessIncome,
            expense: data.businessExpense,
            personalIncome: 0,
            personalExpense: 0,
            businessIncome: data.businessIncome,
            businessExpense: data.businessExpense,
          );
        }
      }).toList();

      print(
        '   After $typeFilter filter: income=${filtered.fold(0.0, (sum, d) => sum + d.income)}, expense=${filtered.fold(0.0, (sum, d) => sum + d.expense)}',
      );
    }

    return filtered;
  }

  double _getMaxY(List<MonthlyComparisonData> data) {
    double maxValue = 0;

    for (var month in data) {
      if (dataFilter != 'Expense' && month.income > maxValue) {
        maxValue = month.income;
      }
      if (dataFilter != 'Income' && month.expense > maxValue) {
        maxValue = month.expense;
      }
    }

    if (maxValue == 0) return 100;
    return (maxValue * 1.2).ceilToDouble();
  }

  String _formatCurrency(double value) {
    if (value.abs() >= 1000000) {
      return '${CurrencyService.instance.format(value)} ${(value / 1000000).toStringAsFixed(1)}M';
    } else if (value.abs() >= 1000) {
      return '${CurrencyService.instance.format(value)} ${(value / 1000).toStringAsFixed(1)}K';
    }
    return '${CurrencyService.instance.format(value)} ${value.toStringAsFixed(0)}';
  }

  String _formatShortCurrency(double value) {
    if (value >= 1000000) {
      return '${CurrencyService.instance.format(value)}';
      // return '${CurrencyService.instance.format(value)} ${(value / 1000000).toStringAsFixed(1)}M';
    } else if (value >= 1000) {
      return '${CurrencyService.instance.format(value)}';
      // return '${CurrencyService.instance.format(value)} ${(value / 1000).toStringAsFixed(0)}K';
    }
    return '${CurrencyService.instance.format(value)}';
  }
}

class MonthlyComparisonData {
  final DateTime month;
  final double income;
  final double expense;
  final double personalIncome;
  final double personalExpense;
  final double businessIncome;
  final double businessExpense;

  MonthlyComparisonData({
    required this.month,
    required this.income,
    required this.expense,
    required this.personalIncome,
    required this.personalExpense,
    required this.businessIncome,
    required this.businessExpense,
  });

  String get monthShort => DateFormat('MMM').format(month);
  String get monthFull => DateFormat('MMMM yyyy').format(month);
}
