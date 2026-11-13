import 'package:lifeflow/core/widgets/motion.dart';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:lifeflow/app/theme/lifeflow_theme.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';
import 'package:lifeflow/services/currency_service.dart';
import 'package:lifeflow/data/models/currency_model.dart';

class EnhancedMonthlyComparisonChart extends StatefulWidget {
  final List<MonthlyComparisonData> allData;
  final DateTime selectedMonth;
  final Function(MonthlyComparisonData)? onBarTap;
  final List<String>? availableCurrencies;

  const EnhancedMonthlyComparisonChart({
    super.key,
    required this.allData,
    required this.selectedMonth,
    this.onBarTap,
    this.availableCurrencies,
  });

  @override
  State<EnhancedMonthlyComparisonChart> createState() =>
      _EnhancedMonthlyComparisonChartState();
}

class _EnhancedMonthlyComparisonChartState
    extends State<EnhancedMonthlyComparisonChart> {
  int touchedGroupIndex = -1;

  late int selectedYear;
  int monthRange = 3;
  String typeFilter = 'All';
  String dataFilter = 'Both';
  // null = show ALL currencies combined (default)
  String? selectedCurrency;

  late List<int> availableYears;

  @override
  void initState() {
    super.initState();
    selectedYear = widget.selectedMonth.year;
    availableYears = _getAvailableYears();
    // Default: no currency filter (show all combined)
    selectedCurrency = null;
  }

  @override
  void didUpdateWidget(EnhancedMonthlyComparisonChart oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.selectedMonth != widget.selectedMonth) {
      setState(() {
        selectedYear = widget.selectedMonth.year;
        availableYears = _getAvailableYears();
      });
    }
  }

  Currency get _displayCurrency =>
      Currencies.fromCode(selectedCurrency ?? CurrencyService.instance.code);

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
    final cardBg = isDark ? const Color(0xFF182537) : const Color(0xFFF8F7F4);
    // The summary strip sits inside the dashboard's translucent glass card
    // now, so it can't use a flat opaque fill like cardBg (that painted as
    // a mismatched solid box on top of the glass tint) — give it the same
    // glass treatment as the filter chips instead.
    final stripBg = _chipAccent.withValues(alpha: isDark ? 0.10 : 0.06);
    final stripBorder = _chipAccent.withValues(alpha: isDark ? 0.22 : 0.14);

    final filteredData = _getFilteredData();
    final maxY = _getMaxY(filteredData);
    final yInterval = _getNiceInterval(maxY);

    final hasData =
        filteredData.isNotEmpty &&
        filteredData.any(
          (d) =>
              (dataFilter != 'Expense' ? d.income > 0 : false) ||
              (dataFilter != 'Income' ? d.expense > 0 : false),
        );

    final currencies =
        widget.availableCurrencies ?? [CurrencyService.instance.code];
    final showCurrencyFilter = currencies.length > 1;

    final barW = monthRange <= 3
        ? 18.0
        : monthRange <= 6
        ? 14.0
        : 10.0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // ── Header + legend
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 10),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  'Monthly Comparison',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: textColor,
                  ),
                ),
              ),
              if (hasData) ...[
                if (dataFilter != 'Expense') _legendDot('Income', incomeColor),
                if (dataFilter == 'Both') const SizedBox(width: 10),
                if (dataFilter != 'Income') _legendDot('Expense', expenseColor),
              ],
            ],
          ),
        ),

        // ── Filters: ROW 1 — year + range + type
        // ── Filters: ROW 2 — data + currency (only if multi-currency)
        // Using Wrap so they never overflow — chips wrap to next line
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Row 1
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  _filterChip(
                    value: selectedYear.toString(),
                    items: availableYears.map((y) => y.toString()).toList(),
                    onChanged: (v) =>
                        setState(() => selectedYear = int.parse(v!)),
                    isDark: isDark,
                  ),
                  _filterChip(
                    value: '$monthRange month${monthRange > 1 ? 's' : ''}',
                    items: ['1 month', '3 months', '6 months', '12 months'],
                    onChanged: (v) => setState(
                      () => monthRange = int.parse(v!.split(' ')[0]),
                    ),
                    isDark: isDark,
                  ),
                  _filterChip(
                    value: typeFilter,
                    items: ['All', 'Personal', 'Business'],
                    onChanged: (v) => setState(() => typeFilter = v!),
                    isDark: isDark,
                  ),
                ],
              ),
              const SizedBox(height: 6),
              // Row 2
              Row(
                children: [
                  Expanded(
                    // ← ADD Expanded
                    child: _filterChip(
                      value: dataFilter,
                      items: ['Both', 'Income', 'Expense'],
                      onChanged: (v) => setState(() => dataFilter = v!),
                      isDark: isDark,
                    ),
                  ),
                  if (showCurrencyFilter) ...[
                    const SizedBox(width: 6),
                    Expanded(
                      // ← ADD Expanded
                      child: _currencyChip(
                        currencies: currencies,
                        selected: selectedCurrency,
                        onChanged: (v) => setState(() => selectedCurrency = v),
                        isDark: isDark,
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),

        const SizedBox(height: 12),

        // ── Chart or empty state
        if (!hasData)
          SizedBox(
            height: 200,
            child: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.bar_chart, size: 44, color: Colors.grey[400]),
                  const SizedBox(height: 10),
                  Text(
                    _emptyMessage(),
                    style: TextStyle(color: Colors.grey[500], fontSize: 13),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          )
        else
          Padding(
            padding: const EdgeInsets.only(left: 6, right: 12),
            child: SizedBox(
              height: 230,
              // Bars grow up from zero the first time; later changes (filters,
              // year, new data) animate from the old heights.
              child: GrowIn(
                builder: (context, grow) => BarChart(
                  BarChartData(
                    alignment: BarChartAlignment.spaceAround,
                    maxY: maxY,
                    minY: 0,
                    barTouchData: BarTouchData(
                      enabled: true,
                      touchCallback: (event, response) {
                        setState(() {
                          if (!event.isInterestedForInteractions ||
                              response?.spot == null) {
                            touchedGroupIndex = -1;
                            return;
                          }
                          touchedGroupIndex =
                              response!.spot!.touchedBarGroupIndex;
                          if (event is FlTapUpEvent &&
                              touchedGroupIndex < filteredData.length) {
                            widget.onBarTap?.call(
                              filteredData[touchedGroupIndex],
                            );
                          }
                        });
                      },
                      touchTooltipData: BarTouchTooltipData(
                        getTooltipColor: (_) => cardBg,
                        tooltipRoundedRadius: 8,
                        tooltipPadding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        tooltipMargin: 6,
                        getTooltipItem: (group, gi, rod, ri) {
                          if (gi >= filteredData.length) return null;
                          final d = filteredData[gi];
                          final isInc = ri == 0 && dataFilter != 'Expense';
                          final val = isInc ? d.income : d.expense;
                          return BarTooltipItem(
                            '${d.monthShort}  ${isInc ? 'Income' : 'Expense'}\n',
                            TextStyle(
                              color: textColor.withValues(alpha: 0.65),
                              fontSize: 11,
                              fontWeight: FontWeight.w500,
                            ),
                            children: [
                              TextSpan(
                                text: _fmtTooltip(val),
                                style: TextStyle(
                                  color: isInc ? incomeColor : expenseColor,
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          );
                        },
                      ),
                    ),
                    titlesData: FlTitlesData(
                      bottomTitles: AxisTitles(
                        sideTitles: SideTitles(
                          showTitles: true,
                          reservedSize: 26,
                          getTitlesWidget: (v, _) {
                            final i = v.toInt();
                            if (i < 0 || i >= filteredData.length) {
                              return const SizedBox();
                            }
                            final isCurrent =
                                filteredData[i].month.month ==
                                    widget.selectedMonth.month &&
                                filteredData[i].month.year ==
                                    widget.selectedMonth.year;
                            return Padding(
                              padding: const EdgeInsets.only(top: 5),
                              child: Text(
                                filteredData[i].monthShort,
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: isCurrent
                                      ? FontWeight.w700
                                      : FontWeight.w400,
                                  color: isCurrent
                                      ? Theme.of(context).colorScheme.primary
                                      : textColor.withValues(alpha: 0.5),
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                      leftTitles: AxisTitles(
                        sideTitles: SideTitles(
                          showTitles: true,
                          reservedSize: 46,
                          interval: yInterval,
                          getTitlesWidget: (v, _) => Text(
                            _fmtAxis(v),
                            style: TextStyle(
                              fontSize: 10,
                              color: textColor.withValues(alpha: 0.45),
                            ),
                          ),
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
                      horizontalInterval: yInterval,
                      getDrawingHorizontalLine: (_) => FlLine(
                        color: gridColor,
                        strokeWidth: 0.7,
                        dashArray: [4, 4],
                      ),
                    ),
                    borderData: FlBorderData(
                      show: true,
                      border: Border(
                        bottom: BorderSide(color: gridColor),
                        left: BorderSide(color: gridColor),
                      ),
                    ),
                    barGroups: filteredData.asMap().entries.map((e) {
                      final i = e.key;
                      final d = e.value;
                      final touched = i == touchedGroupIndex;
                      final w = touched ? barW + 2 : barW;
                      return BarChartGroupData(
                        x: i,
                        barsSpace: 3,
                        barRods: [
                          if (dataFilter != 'Expense')
                            BarChartRodData(
                              toY: d.income * grow,
                              color: incomeColor.withValues(
                                alpha: touched ? 1.0 : 0.85,
                              ),
                              width: w,
                              borderRadius: const BorderRadius.vertical(
                                top: Radius.circular(4),
                              ),
                            ),
                          if (dataFilter != 'Income')
                            BarChartRodData(
                              toY: d.expense * grow,
                              color: expenseColor.withValues(
                                alpha: touched ? 1.0 : 0.85,
                              ),
                              width: w,
                              borderRadius: const BorderRadius.vertical(
                                top: Radius.circular(4),
                              ),
                            ),
                        ],
                      );
                    }).toList(),
                  ),
                  duration: LifeFlowMotion.chartDuration,
                  curve: LifeFlowMotion.curve,
                ),
              ),
            ),
          ),

        // ── Summary strip
        if (hasData)
          _summaryStrip(
            filteredData,
            incomeColor,
            expenseColor,
            textColor,
            stripBg,
            stripBorder,
          ),

        const SizedBox(height: 4),
      ],
    );
  }

  // WIDGETS

  Widget _legendDot(String label, Color color) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Container(
        width: 7,
        height: 7,
        decoration: BoxDecoration(color: color, shape: BoxShape.circle),
      ),
      const SizedBox(width: 4),
      Text(
        label,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w500,
          color: Theme.of(context).brightness == Brightness.dark
              ? Colors.white60
              : Colors.black54,
        ),
      ),
    ],
  );

  // Brand accent (same blue as the Quick Add badge/FAB gradient) used to
  // tint these chips as translucent glass pills instead of flat rectangles.
  static const _chipAccent = LifeFlowPalette.brandEnd;

  Widget _filterChip({
    required String value,
    required List<String> items,
    required ValueChanged<String?> onChanged,
    required bool isDark,
  }) => Container(
    height: 32,
    padding: const EdgeInsets.symmetric(horizontal: 10),
    decoration: BoxDecoration(
      color: Color.alphaBlend(
        _chipAccent.withValues(alpha: isDark ? 0.16 : 0.08),
        isDark ? const Color(0xFF1B2636) : Colors.white,
      ),
      borderRadius: BorderRadius.circular(16),
      border: Border.all(
        color: _chipAccent.withValues(alpha: isDark ? 0.30 : 0.20),
      ),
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
        icon: Icon(
          Icons.arrow_drop_down,
          size: 16,
          color: isDark ? Colors.white38 : Colors.black38,
        ),
        dropdownColor: isDark ? const Color(0xFF182537) : Colors.white,
        items: items
            .map((s) => DropdownMenuItem(value: s, child: Text(s)))
            .toList(),
        onChanged: onChanged,
      ),
    ),
  );

  // Currency chip — null = "All currencies"
  Widget _currencyChip({
    required List<String> currencies,
    required String? selected,
    required ValueChanged<String?> onChanged,
    required bool isDark,
  }) {
    // Build the items list: first item is "All" (null value)
    final allItems = <DropdownMenuItem<String>>[
      DropdownMenuItem<String>(
        value: '__all__',
        child: Text(
          'All currencies',
          style: TextStyle(
            fontSize: 12,
            color: isDark ? Colors.white : Colors.black87,
          ),
        ),
      ),
      ...currencies.map(
        (code) => DropdownMenuItem<String>(
          value: code,
          child: _currencyRow(code, isDark),
        ),
      ),
    ];

    final currentValue = selected ?? '__all__';

    return Container(
      height: 32,
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(
        color: Color.alphaBlend(
          _chipAccent.withValues(alpha: isDark ? 0.16 : 0.08),
          isDark ? const Color(0xFF1B2636) : Colors.white,
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: _chipAccent.withValues(alpha: isDark ? 0.30 : 0.20),
        ),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: currentValue,
          isDense: true,
          icon: Icon(
            Icons.arrow_drop_down,
            size: 16,
            color: isDark ? Colors.white38 : Colors.black38,
          ),
          dropdownColor: isDark ? const Color(0xFF182537) : Colors.white,
          selectedItemBuilder: (_) {
            // Compact display for selected item
            final allOptions = ['__all__', ...currencies];
            return allOptions.map<Widget>((code) {
              if (code == '__all__') {
                return Center(
                  child: Text(
                    'All',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: isDark ? Colors.white : Colors.black87,
                    ),
                  ),
                );
              }
              return _currencyRow(code, isDark, compact: true);
            }).toList();
          },
          items: allItems,
          onChanged: (v) => onChanged(v == '__all__' ? null : v),
        ),
      ),
    );
  }

  Widget _currencyRow(String code, bool isDark, {bool compact = false}) {
    final curr = Currencies.fromCode(code);
    final isDefault = code == CurrencyService.instance.code;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (curr.pngAsset != null)
          Image.asset(
            curr.pngAsset!,
            width: compact ? 12 : 14,
            height: compact ? 12 : 14,
            color: isDark ? Colors.white70 : Colors.black87,
            colorBlendMode: BlendMode.srcIn,
          )
        else
          Text(
            curr.symbol,
            style: TextStyle(
              fontSize: compact ? 11 : 13,
              fontWeight: FontWeight.bold,
              color: isDark ? Colors.white : Colors.black87,
            ),
          ),
        const SizedBox(width: 4),
        Text(
          curr.code,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w500,
            color: isDark ? Colors.white : Colors.black87,
          ),
        ),
        if (!compact && isDefault) ...[
          const SizedBox(width: 5),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
            decoration: BoxDecoration(
              color: Theme.of(
                context,
              ).colorScheme.primary.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(3),
            ),
            child: Text(
              'Default',
              style: TextStyle(
                fontSize: 9,
                fontWeight: FontWeight.w600,
                color: Theme.of(context).colorScheme.primary,
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _summaryStrip(
    List<MonthlyComparisonData> data,
    Color incomeColor,
    Color expenseColor,
    Color textColor,
    Color stripBg,
    Color stripBorder,
  ) {
    final totalIncome = data.fold<double>(0, (s, d) => s + d.income);
    final totalExpense = data.fold<double>(0, (s, d) => s + d.expense);
    final net = totalIncome - totalExpense;

    return Container(
      margin: const EdgeInsets.fromLTRB(16, 6, 16, 12),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        color: stripBg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: stripBorder),
      ),
      child: Row(
        children: [
          if (dataFilter != 'Expense')
            Expanded(
              child: _summaryCol(
                'Income',
                _fmtTooltip(totalIncome),
                incomeColor,
                textColor,
              ),
            ),
          if (dataFilter != 'Expense' && dataFilter != 'Income')
            Container(
              width: 1,
              height: 28,
              color: textColor.withValues(alpha: 0.1),
            ),
          if (dataFilter != 'Income')
            Expanded(
              child: _summaryCol(
                'Expense',
                _fmtTooltip(totalExpense),
                expenseColor,
                textColor,
              ),
            ),
          if (dataFilter == 'Both') ...[
            Container(
              width: 1,
              height: 28,
              color: textColor.withValues(alpha: 0.1),
            ),
            Expanded(
              child: _summaryCol(
                'Net',
                _fmtTooltip(net),
                net >= 0 ? incomeColor : expenseColor,
                textColor,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _summaryCol(
    String label,
    String value,
    Color valueColor,
    Color textColor,
  ) => Column(
    crossAxisAlignment: CrossAxisAlignment.center,
    children: [
      Text(
        label,
        style: TextStyle(
          fontSize: 11,
          color: textColor.withValues(alpha: 0.48),
        ),
      ),
      const SizedBox(height: 3),
      FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(
          value,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: valueColor,
          ),
        ),
      ),
    ],
  );

  // FORMATTERS

  String _fmtTooltip(double v) {
    final sym = _displayCurrency.symbol;
    if (v.abs() >= 1000000) return '$sym${(v / 1000000).toStringAsFixed(2)}M';
    if (v.abs() >= 1000) return '$sym${(v / 1000).toStringAsFixed(1)}K';
    return _displayCurrency.format(v);
  }

  String _fmtAxis(double v) {
    if (v == 0) return '0';
    if (v >= 1000000) return '${(v / 1000000).toStringAsFixed(1)}M';
    if (v >= 1000) return '${(v / 1000).toStringAsFixed(0)}K';
    return v.toStringAsFixed(0);
  }

  // MATH

  double _getNiceInterval(double maxY) {
    if (maxY <= 0) return 20;
    final raw = maxY / 5;
    final mag = math.pow(10, (math.log(raw) / math.ln10).floor()).toDouble();
    final norm = raw / mag;
    double nice;
    if (norm <= 1.5) {
      nice = 1;
    } else if (norm <= 3) {
      nice = 2;
    } else if (norm <= 7) {
      nice = 5;
    } else {
      nice = 10;
    }
    return nice * mag;
  }

  double _getMaxY(List<MonthlyComparisonData> data) {
    double max = 0;
    for (final m in data) {
      if (dataFilter != 'Expense' && m.income > max) max = m.income;
      if (dataFilter != 'Income' && m.expense > max) max = m.expense;
    }
    if (max == 0) return 100;
    final interval = _getNiceInterval(max * 1.2);
    return ((max * 1.2) / interval).ceil() * interval;
  }

  // DATA

  String _emptyMessage() {
    if (selectedCurrency != null) {
      return 'No ${dataFilter == 'Both' ? 'transactions' : dataFilter.toLowerCase()} in ${Currencies.fromCode(selectedCurrency!).code}\nfor this period';
    }
    if (typeFilter == 'Personal') {
      return 'No personal transactions\nfor this period';
    }
    if (typeFilter == 'Business') {
      return 'No business transactions\nfor this period';
    }
    return 'No data for selected filters';
  }

  List<int> _getAvailableYears() {
    final cur = DateTime.now().year;
    final fromData = widget.allData.map((d) => d.month.year).toSet();
    return {
      ...fromData,
      cur,
      cur - 1,
      cur - 2,
      widget.selectedMonth.year,
    }.toList()..sort((a, b) => b.compareTo(a));
  }

  List<MonthlyComparisonData> _getFilteredData() {
    final end = DateTime(selectedYear, widget.selectedMonth.month, 1);
    final start = DateTime(end.year, end.month - monthRange + 1, 1);

    // 1. Filter by date range
    var data =
        widget.allData
            .where((d) => !d.month.isBefore(start) && !d.month.isAfter(end))
            .toList()
          ..sort((a, b) => a.month.compareTo(b.month));

    // 2. Filter by personal/business scope
    if (typeFilter != 'All') {
      data = data.map((d) {
        final p = typeFilter == 'Personal';
        return MonthlyComparisonData(
          month: d.month,
          income: p ? d.personalIncome : d.businessIncome,
          expense: p ? d.personalExpense : d.businessExpense,
          personalIncome: d.personalIncome,
          personalExpense: d.personalExpense,
          businessIncome: d.businessIncome,
          businessExpense: d.businessExpense,
        );
      }).toList();
    }

    // 3. Filter by currency — ONLY show amounts for the selected currency
    // This requires the parent to pass per-currency data.
    // If selectedCurrency is set, filter the allData to only include
    // transactions for that currency using the currencyBreakdown map.
    if (selectedCurrency != null) {
      data = data.map((d) {
        double inc;
        double exp;

        if (d.incomeByCode.isNotEmpty || d.expenseByCode.isNotEmpty) {
          // Maps are populated — filter precisely
          inc = d.incomeByCode[selectedCurrency] ?? 0.0;
          exp = d.expenseByCode[selectedCurrency] ?? 0.0;
        } else {
          // Maps not populated yet — fall back:
          // show total only if selectedCurrency is the default currency
          final isDefault = selectedCurrency == CurrencyService.instance.code;
          inc = isDefault ? d.income : 0.0;
          exp = isDefault ? d.expense : 0.0;
        }

        return MonthlyComparisonData(
          month: d.month,
          income: inc,
          expense: exp,
          personalIncome: d.personalIncome,
          personalExpense: d.personalExpense,
          businessIncome: d.businessIncome,
          businessExpense: d.businessExpense,
          incomeByCode: d.incomeByCode,
          expenseByCode: d.expenseByCode,
        );
      }).toList();
    }

    return data;
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// DATA MODEL — extended with per-currency breakdown maps

class MonthlyComparisonData {
  final DateTime month;
  final double income;
  final double expense;
  final double personalIncome;
  final double personalExpense;
  final double businessIncome;
  final double businessExpense;

  /// Per-currency totals — key = currency code (e.g. 'AED', 'USD')
  /// These are populated by the dashboard controller
  final Map<String, double> incomeByCode;
  final Map<String, double> expenseByCode;

  MonthlyComparisonData({
    required this.month,
    required this.income,
    required this.expense,
    required this.personalIncome,
    required this.personalExpense,
    required this.businessIncome,
    required this.businessExpense,
    this.incomeByCode = const {},
    this.expenseByCode = const {},
  });

  String get monthShort => DateFormat('MMM').format(month);
  String get monthFull => DateFormat('MMMM yyyy').format(month);
}
