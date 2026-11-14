import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:lifeflow/app/theme/lifeflow_theme.dart';
import 'package:lifeflow/core/widgets/card_kit.dart';
import 'package:lifeflow/core/widgets/currency_symbol.dart';
import 'package:lifeflow/core/widgets/motion.dart';
import 'package:lifeflow/data/models/currency_model.dart';
import 'package:lifeflow/services/currency_service.dart';

/// The currency a chart should start on: the app's default currency when
/// there is data in it, otherwise the first currency that has data.
String initialChartCurrency(List<String>? available) {
  final def = CurrencyService.instance.code;
  if (available == null || available.isEmpty || available.contains(def)) {
    return def;
  }
  return available.first;
}

/// Default currency first, the rest A–Z.
List<String> sortedChartCurrencies(List<String>? available) {
  final def = CurrencyService.instance.code;
  final list = {...?available, if (available == null) def}.toList()
    ..sort((a, b) {
      if (a == def) return -1;
      if (b == def) return 1;
      return a.compareTo(b);
    });
  return list;
}

/// Currency label for chart pills and menus: symbol + code.
Widget chartCurrencyLabel(String code, {required bool inMenu}) {
  final isDefault = code == CurrencyService.instance.code;
  return Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      CurrencySymbol(code, size: 13, fontWeight: FontWeight.w800),
      const SizedBox(width: 5),
      Text(code),
      if (inMenu && isDefault) ...[
        const SizedBox(width: 6),
        const Text(
          'Default',
          style: TextStyle(fontSize: 11, fontWeight: FontWeight.w500),
        ),
      ],
    ],
  );
}

/// Dashboard card: income vs expense bars per month.
class EnhancedMonthlyComparisonChart extends StatefulWidget {
  final List<MonthlyComparisonData> allData;
  final DateTime selectedMonth;
  final Function(MonthlyComparisonData)? onBarTap;
  final List<String>? availableCurrencies;

  /// Card colour; defaults to the dashboard's.
  final Color? cardColor;

  const EnhancedMonthlyComparisonChart({
    super.key,
    required this.allData,
    required this.selectedMonth,
    this.onBarTap,
    this.availableCurrencies,
    this.cardColor,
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
  bool showIncome = true;
  bool showExpense = true;

  /// Always one currency — amounts in different currencies are never
  /// added together.
  late String selectedCurrency;

  late List<int> availableYears;

  String get dataFilter => showIncome && showExpense
      ? 'Both'
      : showIncome
      ? 'Income'
      : 'Expense';

  @override
  void initState() {
    super.initState();
    selectedYear = widget.selectedMonth.year;
    availableYears = _getAvailableYears();
    selectedCurrency = initialChartCurrency(widget.availableCurrencies);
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
    final available = widget.availableCurrencies;
    if (available != null &&
        available.isNotEmpty &&
        !available.contains(selectedCurrency)) {
      selectedCurrency = initialChartCurrency(available);
    }
  }

  Currency get _displayCurrency => Currencies.fromCode(selectedCurrency);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final incomeColor = isDark
        ? LifeFlowPalette.darkSuccess
        : LifeFlowPalette.lightSuccess;
    final expenseColor = isDark
        ? LifeFlowPalette.darkDanger
        : LifeFlowPalette.lightDanger;
    final accent = LifeFlowPalette.brandEndOf(context);
    final textColor = theme.colorScheme.onSurface;
    final gridColor = theme.dividerColor;
    final tooltipBg = isDark ? const Color(0xFF1E293B) : Colors.white;

    final filteredData = _getFilteredData();
    final maxY = _getMaxY(filteredData);
    final yInterval = _getNiceInterval(maxY);

    final hasData =
        filteredData.isNotEmpty &&
        filteredData.any(
          (d) => (showIncome && d.income > 0) || (showExpense && d.expense > 0),
        );

    final currencies = sortedChartCurrencies(widget.availableCurrencies);

    final barW = monthRange <= 3
        ? 18.0
        : monthRange <= 6
        ? 14.0
        : 9.0;

    final periodLabel = filteredData.isEmpty
        ? ''
        : filteredData.length == 1
        ? filteredData.first.monthFull
        : '${DateFormat('MMM').format(filteredData.first.month)} – '
              '${DateFormat('MMM y').format(filteredData.last.month)}';

    return Container(
      decoration: lifeCardDecoration(
        context,
        widget.cardColor ?? LifeFlowScreenTheme.dashboard(context).card,
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          CardHeader(
            icon: Icons.bar_chart_rounded,
            color: accent,
            title: 'Monthly comparison',
            subtitle: periodLabel.isEmpty
                ? 'Income vs expense'
                : 'Income vs expense · $periodLabel',
          ),

          // ── Filters
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 2, 14, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SegmentedPills<int>(
                  accent: accent,
                  selected: monthRange,
                  onChanged: (v) => setState(() {
                    monthRange = v;
                    touchedGroupIndex = -1;
                  }),
                  options: const [(1, '1M'), (3, '3M'), (6, '6M'), (12, '12M')],
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    ChoicePill<int>(
                      tooltip: 'Year',
                      icon: Icons.calendar_month_rounded,
                      accent: accent,
                      value: selectedYear,
                      values: availableYears,
                      labelOf: (y, {required inMenu}) => Text('$y'),
                      onChanged: (y) => setState(() => selectedYear = y),
                    ),
                    ChoicePill<String>(
                      tooltip: 'Personal or business',
                      icon: Icons.work_outline_rounded,
                      accent: accent,
                      value: typeFilter,
                      values: const ['All', 'Personal', 'Business'],
                      labelOf: (t, {required inMenu}) =>
                          Text(t == 'All' && !inMenu ? 'All types' : t),
                      onChanged: (t) => setState(() => typeFilter = t),
                    ),
                    if (currencies.length > 1)
                      ChoicePill<String>(
                        tooltip: 'Currency',
                        accent: accent,
                        value: selectedCurrency,
                        values: currencies,
                        labelOf: chartCurrencyLabel,
                        onChanged: (c) => setState(() => selectedCurrency = c),
                      ),
                  ],
                ),
              ],
            ),
          ),

          const SizedBox(height: 12),

          // ── Chart or empty state
          if (!hasData)
            SizedBox(
              height: 190,
              child: Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.bar_chart_rounded,
                      size: 44,
                      color: theme.dividerColor,
                    ),
                    const SizedBox(height: 10),
                    Text(
                      _emptyMessage(),
                      style: theme.textTheme.bodySmall,
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            )
          else
            Padding(
              padding: const EdgeInsets.only(left: 6, right: 14),
              child: SizedBox(
                height: 220,
                // Bars grow up from zero the first time; later changes
                // (filters, year, new data) animate from the old heights.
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
                          getTooltipColor: (_) => tooltipBg,
                          tooltipRoundedRadius: 10,
                          tooltipBorder: BorderSide(color: gridColor),
                          tooltipPadding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 6,
                          ),
                          tooltipMargin: 6,
                          getTooltipItem: (group, gi, rod, ri) {
                            if (gi >= filteredData.length) return null;
                            final d = filteredData[gi];
                            final isInc = ri == 0 && showIncome;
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
                                    fontWeight: FontWeight.w800,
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
                            reservedSize: 28,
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
                              final label = Text(
                                filteredData[i].monthShort,
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: isCurrent
                                      ? FontWeight.w800
                                      : FontWeight.w500,
                                  color: isCurrent
                                      ? Colors.white
                                      : textColor.withValues(alpha: 0.5),
                                ),
                              );
                              return Padding(
                                padding: const EdgeInsets.only(top: 5),
                                child: isCurrent
                                    ? Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 6,
                                          vertical: 2,
                                        ),
                                        decoration: BoxDecoration(
                                          color: accent,
                                          borderRadius: BorderRadius.circular(
                                            99,
                                          ),
                                        ),
                                        child: label,
                                      )
                                    : label,
                              );
                            },
                          ),
                        ),
                        leftTitles: AxisTitles(
                          sideTitles: SideTitles(
                            showTitles: true,
                            reservedSize: 42,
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
                          color: gridColor.withValues(alpha: 0.7),
                          strokeWidth: 0.8,
                          dashArray: [4, 4],
                        ),
                      ),
                      borderData: FlBorderData(show: false),
                      barGroups: filteredData.asMap().entries.map((e) {
                        final i = e.key;
                        final d = e.value;
                        final touched = i == touchedGroupIndex;
                        final w = touched ? barW + 2 : barW;
                        BarChartRodData rod(double v, Color c) =>
                            BarChartRodData(
                              toY: v * grow,
                              width: w,
                              gradient: LinearGradient(
                                begin: Alignment.bottomCenter,
                                end: Alignment.topCenter,
                                colors: [
                                  c.withValues(alpha: touched ? 0.85 : 0.55),
                                  c,
                                ],
                              ),
                              borderRadius: const BorderRadius.vertical(
                                top: Radius.circular(6),
                              ),
                              backDrawRodData: BackgroundBarChartRodData(
                                show: true,
                                toY: maxY,
                                color: c.withValues(alpha: 0.05),
                              ),
                            );
                        return BarChartGroupData(
                          x: i,
                          barsSpace: 4,
                          barRods: [
                            if (showIncome) rod(d.income, incomeColor),
                            if (showExpense) rod(d.expense, expenseColor),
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

          // ── Legend (tap to show / hide a series)
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 10, 14, 0),
            child: Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                LegendToggle(
                  label: 'Income',
                  color: incomeColor,
                  on: showIncome,
                  onTap: () => setState(() {
                    showIncome = !showIncome;
                    if (!showIncome && !showExpense) showExpense = true;
                    touchedGroupIndex = -1;
                  }),
                ),
                LegendToggle(
                  label: 'Expense',
                  color: expenseColor,
                  on: showExpense,
                  onTap: () => setState(() {
                    showExpense = !showExpense;
                    if (!showIncome && !showExpense) showIncome = true;
                    touchedGroupIndex = -1;
                  }),
                ),
              ],
            ),
          ),

          // ── Totals for the period
          if (hasData) _summaryStrip(filteredData, incomeColor, expenseColor),

          const SizedBox(height: 14),
        ],
      ),
    );
  }

  Widget _summaryStrip(
    List<MonthlyComparisonData> data,
    Color incomeColor,
    Color expenseColor,
  ) {
    final totalIncome = data.fold<double>(0, (s, d) => s + d.income);
    final totalExpense = data.fold<double>(0, (s, d) => s + d.expense);
    final net = totalIncome - totalExpense;

    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 0),
      child: StatTiles(
        tiles: [
          if (showIncome)
            StatTile('Income', _fmtTooltip(totalIncome), incomeColor),
          if (showExpense)
            StatTile('Expense', _fmtTooltip(totalExpense), expenseColor),
          if (showIncome && showExpense)
            StatTile(
              'Net',
              _fmtTooltip(net),
              net >= 0 ? incomeColor : expenseColor,
            ),
        ],
      ),
    );
  }

  // FORMATTERS

  String _fmtTooltip(double v) {
    final sym = _displayCurrency.symbol;
    final neg = v < 0 ? '-' : '';
    final a = v.abs();
    if (a >= 1000000) return '$neg$sym${(a / 1000000).toStringAsFixed(2)}M';
    if (a >= 1000) return '$neg$sym${(a / 1000).toStringAsFixed(1)}K';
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
      if (showIncome && m.income > max) max = m.income;
      if (showExpense && m.expense > max) max = m.expense;
    }
    if (max == 0) return 100;
    final interval = _getNiceInterval(max * 1.2);
    return ((max * 1.2) / interval).ceil() * interval;
  }

  // DATA

  String _emptyMessage() {
    final what = dataFilter == 'Both'
        ? 'transactions'
        : dataFilter.toLowerCase();
    final scope = typeFilter == 'All' ? '' : '${typeFilter.toLowerCase()} ';
    return 'No $scope$what in $selectedCurrency\nfor this period';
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

  /// Months in range, with income / expense for the chosen currency and
  /// personal / business filter.
  List<MonthlyComparisonData> _getFilteredData() {
    final end = DateTime(selectedYear, widget.selectedMonth.month, 1);
    final start = DateTime(end.year, end.month - monthRange + 1, 1);

    final inRange =
        widget.allData
            .where((d) => !d.month.isBefore(start) && !d.month.isAfter(end))
            .toList()
          ..sort((a, b) => a.month.compareTo(b.month));

    return [
      for (final d in inRange)
        () {
          final t = d.totals(currency: selectedCurrency, scope: typeFilter);
          return MonthlyComparisonData(
            month: d.month,
            income: t.income,
            expense: t.expense,
            personalIncome: d.personalIncome,
            personalExpense: d.personalExpense,
            businessIncome: d.businessIncome,
            businessExpense: d.businessExpense,
          );
        }(),
    ];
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

  /// Personal-scope part of [incomeByCode] / [expenseByCode]; the business
  /// part is the difference.
  final Map<String, double> personalIncomeByCode;
  final Map<String, double> personalExpenseByCode;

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
    this.personalIncomeByCode = const {},
    this.personalExpenseByCode = const {},
  });

  /// Income and expense in one [currency] for one [scope] ('All',
  /// 'Personal' or 'Business'). Amounts in different currencies are never
  /// added together. Without per-currency figures (older callers), the
  /// overall totals for the scope are used.
  ({double income, double expense}) totals({
    required String currency,
    String scope = 'All',
  }) {
    if (incomeByCode.isEmpty && expenseByCode.isEmpty) {
      return switch (scope) {
        'Personal' => (income: personalIncome, expense: personalExpense),
        'Business' => (income: businessIncome, expense: businessExpense),
        _ => (income: income, expense: expense),
      };
    }
    final inc = incomeByCode[currency] ?? 0;
    final exp = expenseByCode[currency] ?? 0;
    final pInc = personalIncomeByCode[currency] ?? 0;
    final pExp = personalExpenseByCode[currency] ?? 0;
    return switch (scope) {
      'Personal' => (income: pInc, expense: pExp),
      'Business' => (income: inc - pInc, expense: exp - pExp),
      _ => (income: inc, expense: exp),
    };
  }

  String get monthShort => DateFormat('MMM').format(month);
  String get monthFull => DateFormat('MMMM yyyy').format(month);
}
