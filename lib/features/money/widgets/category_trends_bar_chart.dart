import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';

/// 📊 CATEGORY TRENDS BAR CHART
/// Shows how spending in each category changed over the last 6 months
///
/// Features:
/// - Multi-series bar chart (one series per category)
/// - Last 6 months view
/// - Category filter to show/hide specific categories
/// - Trend indicators (up/down arrows)
/// - Summary with total and average per category

class CategoryTrendsBarChart extends StatefulWidget {
  final List<CategoryTrendData> data;
  final Function(String categoryName, int monthIndex)? onBarTap;

  const CategoryTrendsBarChart({super.key, required this.data, this.onBarTap});

  @override
  State<CategoryTrendsBarChart> createState() => _CategoryTrendsBarChartState();
}

class _CategoryTrendsBarChartState extends State<CategoryTrendsBarChart> {
  int touchedGroupIndex = -1;
  Set<String> selectedCategories = {};

  @override
  void initState() {
    super.initState();
    // Initially show top 5 categories by total spending
    if (widget.data.isNotEmpty) {
      final sortedCategories = [...widget.data]
        ..sort((a, b) => b.totalSpending.compareTo(a.totalSpending));
      selectedCategories = sortedCategories
          .take(5)
          .map((c) => c.categoryName)
          .toSet();
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textColor = isDark ? Colors.white : Colors.black87;
    final gridColor = isDark ? Colors.white24 : Colors.black12;

    // Filter data to show only selected categories
    final displayData = widget.data
        .where((cat) => selectedCategories.contains(cat.categoryName))
        .toList();

    final maxY = _getMaxY(displayData);
    final hasData = displayData.isNotEmpty && maxY > 0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Header
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Category Trends',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                  color: textColor,
                ),
              ),

              // Filter button
              TextButton.icon(
                onPressed: () => _showCategoryFilter(context),
                icon: const Icon(Icons.filter_list, size: 18),
                label: Text(
                  '${selectedCategories.length} selected',
                  style: const TextStyle(fontSize: 14),
                ),
              ),
            ],
          ),
        ),

        // Legend
        if (hasData)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Wrap(
              spacing: 12,
              runSpacing: 8,
              children: displayData.map((cat) {
                return _buildLegendItem(cat.categoryName, cat.color);
              }).toList(),
            ),
          ),

        // Chart or empty state
        if (!hasData)
          Container(
            height: 300,
            alignment: Alignment.center,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.show_chart, size: 48, color: Colors.grey[400]),
                const SizedBox(height: 12),
                Text(
                  'No category data available',
                  style: TextStyle(color: Colors.grey[600], fontSize: 14),
                ),
                const SizedBox(height: 8),
                TextButton(
                  onPressed: () => _showCategoryFilter(context),
                  child: const Text('Select categories to display'),
                ),
              ],
            ),
          )
        else
          SizedBox(
            height: 320,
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
                      });
                    },
                    touchTooltipData: BarTouchTooltipData(
                      getTooltipColor: (group) =>
                          isDark ? const Color(0xFF182537) : Colors.white,
                      tooltipRoundedRadius: 8,
                      tooltipPadding: const EdgeInsets.all(8),
                      tooltipMargin: 8,
                      getTooltipItem: (group, groupIndex, rod, rodIndex) {
                        if (rodIndex >= displayData.length) return null;

                        final categoryData = displayData[rodIndex];
                        final monthIndex = groupIndex;
                        final amount = categoryData.monthlyAmounts[monthIndex];

                        return BarTooltipItem(
                          '${categoryData.categoryName}\n',
                          TextStyle(
                            color: textColor,
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                          ),
                          children: [
                            TextSpan(
                              text: _formatCurrency(amount),
                              style: TextStyle(
                                color: categoryData.color,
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
                          final monthIndex = value.toInt();
                          if (monthIndex < 0 || monthIndex >= 6) {
                            return const SizedBox();
                          }

                          final now = DateTime.now();
                          final month = DateTime(
                            now.year,
                            now.month - (5 - monthIndex),
                            1,
                          );

                          return Padding(
                            padding: const EdgeInsets.only(top: 8),
                            child: Text(
                              DateFormat('MMM').format(month),
                              style: TextStyle(
                                color: textColor.withOpacity(0.7),
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          );
                        },
                        reservedSize: 32,
                      ),
                    ),
                    leftTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 48,
                        getTitlesWidget: (value, meta) {
                          return Text(
                            _formatShortCurrency(value),
                            style: TextStyle(
                              color: textColor.withOpacity(0.6),
                              fontSize: 11,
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
                  barGroups: List.generate(6, (monthIndex) {
                    final isTouched = monthIndex == touchedGroupIndex;

                    return BarChartGroupData(
                      x: monthIndex,
                      barRods: displayData.asMap().entries.map((entry) {
                        final categoryData = entry.value;
                        final amount = categoryData.monthlyAmounts[monthIndex];

                        return BarChartRodData(
                          toY: amount,
                          color: categoryData.color,
                          width: isTouched ? 14 : 12,
                          borderRadius: const BorderRadius.vertical(
                            top: Radius.circular(4),
                          ),
                        );
                      }).toList(),
                      barsSpace: 4,
                    );
                  }),
                ),
                swapAnimationDuration: const Duration(milliseconds: 250),
                swapAnimationCurve: Curves.easeInOut,
              ),
            ),
          ),

        // Summary cards
        if (hasData) _buildCategorySummary(displayData, textColor),
      ],
    );
  }

  Widget _buildLegendItem(String label, Color color) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 12,
          height: 12,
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

  Widget _buildCategorySummary(List<CategoryTrendData> data, Color textColor) {
    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Theme.of(context).brightness == Brightness.dark
            ? const Color(0xFF182537)
            : const Color(0xFFF8F7F4),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Top Categories (6 months)',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: textColor,
            ),
          ),
          const SizedBox(height: 12),
          ...data.map((cat) {
            final trend = cat.trend;
            final trendIcon = trend > 5
                ? Icons.trending_up
                : trend < -5
                ? Icons.trending_down
                : Icons.trending_flat;
            final trendColor = trend > 5
                ? Colors.red
                : trend < -5
                ? Colors.green
                : Colors.grey;

            return Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                children: [
                  Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: cat.color,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          cat.categoryName,
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: textColor,
                          ),
                        ),
                        Text(
                          'Avg: ${_formatCurrency(cat.avgMonthlySpending)}',
                          style: TextStyle(
                            fontSize: 12,
                            color: textColor.withOpacity(0.6),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Icon(trendIcon, size: 16, color: trendColor),
                  const SizedBox(width: 4),
                  Text(
                    '${trend > 0 ? "+" : ""}${trend.toStringAsFixed(0)}%',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: trendColor,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Text(
                    _formatCurrency(cat.totalSpending),
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: cat.color,
                    ),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }

  void _showCategoryFilter(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => StatefulBuilder(
        builder: (context, setModalState) {
          return Container(
            decoration: BoxDecoration(
              color: Theme.of(context).scaffoldBackgroundColor,
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(24),
              ),
            ),
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Select Categories',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    TextButton(
                      onPressed: () {
                        setState(() {
                          selectedCategories = widget.data
                              .map((c) => c.categoryName)
                              .toSet();
                        });
                        setModalState(() {});
                      },
                      child: const Text('Select All'),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                ...widget.data.map((cat) {
                  final isSelected = selectedCategories.contains(
                    cat.categoryName,
                  );
                  return CheckboxListTile(
                    value: isSelected,
                    onChanged: (value) {
                      setModalState(() {
                        if (value == true) {
                          selectedCategories.add(cat.categoryName);
                        } else {
                          selectedCategories.remove(cat.categoryName);
                        }
                      });
                      setState(() {});
                    },
                    title: Row(
                      children: [
                        Container(
                          width: 16,
                          height: 16,
                          decoration: BoxDecoration(
                            color: cat.color,
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(child: Text(cat.categoryName)),
                        Text(
                          _formatCurrency(cat.totalSpending),
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey[600],
                          ),
                        ),
                      ],
                    ),
                    dense: true,
                  );
                }),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Done'),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  double _getMaxY(List<CategoryTrendData> data) {
    double maxValue = 0;
    for (var category in data) {
      for (var amount in category.monthlyAmounts) {
        if (amount > maxValue) maxValue = amount;
      }
    }

    if (maxValue == 0) return 100;
    return (maxValue * 1.2).ceilToDouble();
  }

  String _formatCurrency(double value) {
    if (value >= 1000000) {
      return 'AED ${(value / 1000000).toStringAsFixed(1)}M';
    } else if (value >= 1000) {
      return 'AED ${(value / 1000).toStringAsFixed(1)}K';
    }
    return 'AED ${value.toStringAsFixed(0)}';
  }

  String _formatShortCurrency(double value) {
    if (value >= 1000000) {
      return '${(value / 1000000).toStringAsFixed(1)}M';
    } else if (value >= 1000) {
      return '${(value / 1000).toStringAsFixed(0)}K';
    }
    return value.toStringAsFixed(0);
  }
}

/// 📊 DATA MODEL FOR CATEGORY TRENDS
class CategoryTrendData {
  final String categoryName;
  final Color color;
  final List<double> monthlyAmounts; // 6 months worth

  CategoryTrendData({
    required this.categoryName,
    required this.color,
    required this.monthlyAmounts,
  });

  double get totalSpending =>
      monthlyAmounts.fold(0.0, (sum, amount) => sum + amount);
  double get avgMonthlySpending =>
      monthlyAmounts.isNotEmpty ? totalSpending / monthlyAmounts.length : 0.0;

  // Calculate trend (% change from first to last non-zero month)
  double get trend {
    final nonZeroMonths = monthlyAmounts.where((a) => a > 0).toList();
    if (nonZeroMonths.length < 2) return 0;

    final first = nonZeroMonths.first;
    final last = nonZeroMonths.last;

    if (first == 0) return 0;
    return ((last - first) / first) * 100;
  }
}
