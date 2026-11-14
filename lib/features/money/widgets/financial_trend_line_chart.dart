import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:lifeflow/app/theme/lifeflow_theme.dart';
import 'package:lifeflow/core/widgets/card_kit.dart';
import 'package:lifeflow/core/widgets/motion.dart';
import 'package:lifeflow/data/models/currency_model.dart';

import 'monthly_comparison_bar_chart.dart';

/// Dashboard card: running balance and monthly cash flow as lines.
class FinancialTrendLineChart extends StatefulWidget {
  final List<MonthlyComparisonData> allData;
  final DateTime selectedMonth;
  final List<String>? availableCurrencies;

  /// Card colour; defaults to the dashboard's.
  final Color? cardColor;

  const FinancialTrendLineChart({
    super.key,
    required this.allData,
    required this.selectedMonth,
    this.availableCurrencies,
    this.cardColor,
  });

  @override
  State<FinancialTrendLineChart> createState() =>
      _FinancialTrendLineChartState();
}

class _FinancialTrendLineChartState extends State<FinancialTrendLineChart> {
  String _range = '6M';
  String _dataFilter = 'Both';

  /// Always one currency — amounts in different currencies are never
  /// added together.
  late String _currency = initialChartCurrency(widget.availableCurrencies);
  int _touchedIdx = -1;

  Currency get _displayCurrency => Currencies.fromCode(_currency);

  @override
  void didUpdateWidget(FinancialTrendLineChart oldWidget) {
    super.didUpdateWidget(oldWidget);
    final available = widget.availableCurrencies;
    if (available != null &&
        available.isNotEmpty &&
        !available.contains(_currency)) {
      _currency = initialChartCurrency(available);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final balanceColor = LifeFlowPalette.brandEndOf(context);
    final cashFlowColor = isDark
        ? const Color(0xFFFBBF24)
        : const Color(0xFFF59E0B);
    final textColor = theme.colorScheme.onSurface;
    final gridColor = theme.dividerColor.withValues(alpha: 0.7);
    final tooltipBg = isDark ? const Color(0xFF1E293B) : Colors.white;

    final chartPoints = _getChartData();
    final hasData =
        chartPoints.isNotEmpty &&
        chartPoints.any((p) => p.balance != 0 || p.cashFlow != 0);

    final currencies = sortedChartCurrencies(widget.availableCurrencies);
    final showBalance = _dataFilter != 'Cash Flow';
    final showCashFlow = _dataFilter != 'Balance';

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
            icon: Icons.show_chart_rounded,
            color: balanceColor,
            title: 'Financial trends',
            subtitle: 'Running balance and monthly cash flow',
          ),

          // Filters
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 2, 14, 0),
            child: Row(
              children: [
                Expanded(
                  child: SegmentedPills<String>(
                    accent: balanceColor,
                    selected: _range,
                    onChanged: (v) => setState(() {
                      _range = v;
                      _touchedIdx = -1;
                    }),
                    options: const [
                      ('3M', '3M'),
                      ('6M', '6M'),
                      ('YTD', 'YTD'),
                      ('12M', '12M'),
                      ('2Y', '2Y'),
                    ],
                  ),
                ),
                if (currencies.length > 1) ...[
                  const SizedBox(width: 8),
                  ChoicePill<String>(
                    tooltip: 'Currency',
                    accent: balanceColor,
                    value: _currency,
                    values: currencies,
                    labelOf: chartCurrencyLabel,
                    onChanged: (c) => setState(() {
                      _currency = c;
                      _touchedIdx = -1;
                    }),
                  ),
                ],
              ],
            ),
          ),

          const SizedBox(height: 12),

          // Chart or empty state
          if (!hasData)
            SizedBox(
              height: 190,
              child: Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.show_chart_rounded,
                      size: 44,
                      color: theme.dividerColor,
                    ),
                    const SizedBox(height: 10),
                    Text(
                      'No data in $_currency for this period',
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
                // Lines rise from zero the first time; later changes animate.
                child: GrowIn(
                  builder: (context, grow) => LineChart(
                    _buildChartData(
                      chartPoints,
                      balanceColor,
                      cashFlowColor,
                      textColor,
                      gridColor,
                      tooltipBg,
                      grow,
                    ),
                    duration: LifeFlowMotion.chartDuration,
                    curve: LifeFlowMotion.curve,
                  ),
                ),
              ),
            ),

          // Legend (tap to show / hide a line)
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 10, 14, 0),
            child: Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                LegendToggle(
                  label: 'Balance',
                  color: balanceColor,
                  line: true,
                  on: showBalance,
                  onTap: () => setState(() {
                    _dataFilter = showBalance
                        ? 'Cash Flow'
                        : (showCashFlow ? 'Both' : 'Balance');
                    _touchedIdx = -1;
                  }),
                ),
                LegendToggle(
                  label: 'Cash flow',
                  color: cashFlowColor,
                  line: true,
                  on: showCashFlow,
                  onTap: () => setState(() {
                    _dataFilter = showCashFlow
                        ? 'Balance'
                        : (showBalance ? 'Both' : 'Cash Flow');
                    _touchedIdx = -1;
                  }),
                ),
              ],
            ),
          ),

          // Summary strip
          if (hasData)
            _buildSummaryStrip(chartPoints, balanceColor, cashFlowColor),

          const SizedBox(height: 14),
        ],
      ),
    );
  }

  // ── Chart data builder ───────────────────────────────────────────────────────

  LineChartData _buildChartData(
    List<_TrendPoint> pts,
    Color balanceColor,
    Color cashFlowColor,
    Color textColor,
    Color gridColor,
    Color cardBg,
    double grow,
  ) {
    final n = pts.length;
    final showBalance = _dataFilter != 'Cash Flow';
    final showCashFlow = _dataFilter != 'Balance';

    double minY = double.infinity;
    double maxY = double.negativeInfinity;
    for (final p in pts) {
      if (showBalance) {
        if (p.balance < minY) minY = p.balance;
        if (p.balance > maxY) maxY = p.balance;
      }
      if (showCashFlow) {
        if (p.cashFlow < minY) minY = p.cashFlow;
        if (p.cashFlow > maxY) maxY = p.cashFlow;
      }
    }
    if (minY == double.infinity) minY = 0;
    if (maxY == double.negativeInfinity) maxY = 0;

    final range = maxY - minY;
    final pad = range == 0 ? 100.0 : range * 0.2;
    minY = minY - pad;
    maxY = maxY + pad;

    final bars = <LineChartBarData>[];

    if (showBalance) {
      bars.add(
        LineChartBarData(
          spots: List.generate(
            n,
            (i) => FlSpot(i.toDouble(), pts[i].balance * grow),
          ),
          isCurved: true,
          curveSmoothness: 0.3,
          color: balanceColor,
          barWidth: 2.5,
          isStrokeCapRound: true,
          dotData: FlDotData(
            show: true,
            checkToShowDot: (spot, _) =>
                spot.x == (n - 1).toDouble() ||
                spot.x == _touchedIdx.toDouble(),
            getDotPainter: (spot, _, _, _) {
              final isLast = spot.x == (n - 1).toDouble();
              return FlDotCirclePainter(
                radius: isLast ? 5 : 5.5,
                color: isLast ? Colors.white : balanceColor,
                strokeWidth: isLast ? 2.5 : 2,
                strokeColor: balanceColor,
              );
            },
          ),
          belowBarData: BarAreaData(
            show: true,
            color: balanceColor.withValues(alpha: 0.12),
          ),
        ),
      );
    }

    if (showCashFlow) {
      bars.add(
        LineChartBarData(
          spots: List.generate(
            n,
            (i) => FlSpot(i.toDouble(), pts[i].cashFlow * grow),
          ),
          isCurved: true,
          curveSmoothness: 0.35,
          color: cashFlowColor,
          barWidth: 2,
          isStrokeCapRound: true,
          dotData: FlDotData(
            show: true,
            checkToShowDot: (spot, _) =>
                spot.x == (n - 1).toDouble() ||
                spot.x == _touchedIdx.toDouble(),
            getDotPainter: (spot, _, _, _) {
              final isLast = spot.x == (n - 1).toDouble();
              return FlDotCirclePainter(
                radius: isLast ? 4.5 : 5,
                color: isLast ? Colors.white : cashFlowColor,
                strokeWidth: isLast ? 2.5 : 2,
                strokeColor: cashFlowColor,
              );
            },
          ),
          belowBarData: BarAreaData(show: false),
        ),
      );
    }

    final interval = _niceInterval(minY, maxY);

    return LineChartData(
      minX: 0,
      maxX: n > 1 ? (n - 1).toDouble() : 1,
      minY: minY,
      maxY: maxY,
      lineBarsData: bars,
      lineTouchData: LineTouchData(
        enabled: true,
        touchCallback: (event, response) {
          setState(() {
            if (!event.isInterestedForInteractions ||
                response?.lineBarSpots == null) {
              _touchedIdx = -1;
              return;
            }
            _touchedIdx = response!.lineBarSpots!.first.spotIndex;
          });
        },
        touchTooltipData: LineTouchTooltipData(
          getTooltipColor: (_) => cardBg,
          tooltipRoundedRadius: 10,
          tooltipPadding: const EdgeInsets.symmetric(
            horizontal: 12,
            vertical: 8,
          ),
          tooltipMargin: 8,
          getTooltipItems: (spots) {
            return List.generate(spots.length, (listIdx) {
              final spot = spots[listIdx];
              final idx = spot.spotIndex;
              if (idx >= pts.length) return null;
              final p = pts[idx];
              final prev = idx > 0 ? pts[idx - 1] : null;

              // barIndex 0 = first bar added (balance when both, or the only visible)
              final isBalance =
                  (_dataFilter == 'Both' && spot.barIndex == 0) ||
                  _dataFilter == 'Balance';
              final label = isBalance ? 'Balance' : 'Cash Flow';
              final val = isBalance ? p.balance : p.cashFlow;
              final prevVal = prev != null
                  ? (isBalance ? prev.balance : prev.cashFlow)
                  : null;
              final pctChange = (prevVal != null && prevVal != 0)
                  ? ((val - prevVal) / prevVal.abs() * 100)
                  : null;
              final pctStr = pctChange != null
                  ? '\n${pctChange >= 0 ? '▲' : '▼'} ${pctChange.abs().toStringAsFixed(1)}% from prev'
                  : '';
              final color = isBalance ? balanceColor : cashFlowColor;
              final header = listIdx == 0
                  ? '${DateFormat('MMM yyyy').format(p.month)}\n'
                  : '';

              return LineTooltipItem(
                header,
                TextStyle(
                  color: textColor.withValues(alpha: 0.65),
                  fontSize: 11,
                  fontWeight: FontWeight.w500,
                ),
                children: [
                  TextSpan(
                    text: '$label: ${_fmtTooltip(val)}$pctStr',
                    style: TextStyle(
                      color: color,
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              );
            });
          },
        ),
        handleBuiltInTouches: true,
      ),
      titlesData: FlTitlesData(
        bottomTitles: AxisTitles(
          sideTitles: SideTitles(
            showTitles: true,
            reservedSize: 26,
            getTitlesWidget: (v, _) {
              final i = v.toInt();
              if (i < 0 || i >= pts.length) return const SizedBox();
              final isLast = i == n - 1;
              return Padding(
                padding: const EdgeInsets.only(top: 5),
                child: Text(
                  pts[i].monthShort,
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: isLast ? FontWeight.w700 : FontWeight.w400,
                    color: isLast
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
            reservedSize: 52,
            interval: interval > 0 ? interval : 1,
            getTitlesWidget: (v, _) => Text(
              _fmtAxis(v),
              style: TextStyle(
                fontSize: 9,
                color: textColor.withValues(alpha: 0.45),
              ),
            ),
          ),
        ),
        rightTitles: const AxisTitles(
          sideTitles: SideTitles(showTitles: false),
        ),
        topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
      ),
      gridData: FlGridData(
        show: true,
        drawVerticalLine: false,
        getDrawingHorizontalLine: (_) =>
            FlLine(color: gridColor, strokeWidth: 0.8),
      ),
      borderData: FlBorderData(show: false),
      extraLinesData: minY < 0
          ? ExtraLinesData(
              horizontalLines: [
                HorizontalLine(
                  y: 0,
                  color: gridColor.withValues(alpha: 0.8),
                  strokeWidth: 1.2,
                  dashArray: [4, 4],
                ),
              ],
            )
          : const ExtraLinesData(),
    );
  }

  // ── Summary strip ────────────────────────────────────────────────────────────

  /// Figures for the touched month (or the latest), with the change from
  /// the month before.
  Widget _buildSummaryStrip(
    List<_TrendPoint> pts,
    Color balanceColor,
    Color cashFlowColor,
  ) {
    if (pts.isEmpty) return const SizedBox.shrink();
    final idx = _touchedIdx >= 0 && _touchedIdx < pts.length
        ? _touchedIdx
        : pts.length - 1;
    final current = pts[idx];
    final prev = idx > 0 ? pts[idx - 1] : null;

    final showBalance = _dataFilter != 'Cash Flow';
    final showCashFlow = _dataFilter != 'Balance';

    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            DateFormat('MMMM yyyy').format(current.month),
            style: Theme.of(
              context,
            ).textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              if (showBalance)
                Expanded(
                  child: _summaryCol(
                    label: 'Balance',
                    value: current.balance,
                    prevValue: prev?.balance,
                    color: balanceColor,
                  ),
                ),
              if (showBalance && showCashFlow) const SizedBox(width: 8),
              if (showCashFlow)
                Expanded(
                  child: _summaryCol(
                    label: 'Cash flow',
                    value: current.cashFlow,
                    prevValue: prev?.cashFlow,
                    color: cashFlowColor,
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _summaryCol({
    required String label,
    required double value,
    required double? prevValue,
    required Color color,
  }) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final up = isDark
        ? LifeFlowPalette.darkSuccess
        : LifeFlowPalette.lightSuccess;
    final down = isDark
        ? LifeFlowPalette.darkDanger
        : LifeFlowPalette.lightDanger;
    final pctChange = (prevValue != null && prevValue != 0)
        ? ((value - prevValue) / prevValue.abs() * 100)
        : null;
    final pctUp = pctChange == null || pctChange >= 0;

    return Container(
      padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border(left: BorderSide(color: color, width: 3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: theme.textTheme.bodySmall?.copyWith(fontSize: 11)),
          const SizedBox(height: 2),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              _fmtTooltip(value),
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w800,
                color: value >= 0 ? color : down,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
          if (pctChange != null) ...[
            const SizedBox(height: 2),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    pctUp
                        ? Icons.arrow_upward_rounded
                        : Icons.arrow_downward_rounded,
                    size: 11,
                    color: pctUp ? up : down,
                  ),
                  const SizedBox(width: 2),
                  Text(
                    '${pctChange.abs().toStringAsFixed(1)}% vs month before',
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w600,
                      color: pctUp ? up : down,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  // ── Data processing ──────────────────────────────────────────────────────────

  List<_TrendPoint> _getChartData() {
    if (widget.allData.isEmpty) return [];
    final allSorted = [...widget.allData]
      ..sort((a, b) => a.month.compareTo(b.month));

    // Compute cumulative balance from the very beginning of available data
    double running = 0;
    final Map<int, double> balMap = {};
    for (final d in allSorted) {
      running += _getIncome(d) - _getExpense(d);
      balMap[_mk(d.month)] = running;
    }

    final filtered = _filterByRange(allSorted);
    return filtered.map((d) {
      return _TrendPoint(
        month: d.month,
        balance: balMap[_mk(d.month)] ?? 0,
        cashFlow: _getIncome(d) - _getExpense(d),
      );
    }).toList();
  }

  int _mk(DateTime d) => d.year * 100 + d.month;

  double _getIncome(MonthlyComparisonData d) =>
      d.totals(currency: _currency).income;

  double _getExpense(MonthlyComparisonData d) =>
      d.totals(currency: _currency).expense;

  List<MonthlyComparisonData> _filterByRange(
    List<MonthlyComparisonData> sorted,
  ) {
    final cur = DateTime(
      widget.selectedMonth.year,
      widget.selectedMonth.month,
      1,
    );
    final DateTime start;
    if (_range == '3M') {
      start = DateTime(cur.year, cur.month - 2, 1);
    } else if (_range == '6M') {
      start = DateTime(cur.year, cur.month - 5, 1);
    } else if (_range == 'YTD') {
      start = DateTime(cur.year, 1, 1);
    } else if (_range == '12M') {
      start = DateTime(cur.year, cur.month - 11, 1);
    } else {
      // 2Y — same month two years back
      start = DateTime(cur.year - 2, cur.month, 1);
    }
    return sorted
        .where((d) => !d.month.isBefore(start) && !d.month.isAfter(cur))
        .toList();
  }

  // ── Math helpers ─────────────────────────────────────────────────────────────

  double _niceInterval(double minY, double maxY) {
    final range = maxY - minY;
    if (range <= 0) return 100;
    final raw = range / 5;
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

  String _fmtAxis(double v) {
    if (v == 0) return '0';
    final neg = v < 0 ? '-' : '';
    final abs = v.abs();
    if (abs >= 1000000) return '$neg${(abs / 1000000).toStringAsFixed(1)}M';
    if (abs >= 1000) return '$neg${(abs / 1000).toStringAsFixed(0)}K';
    return v.toStringAsFixed(0);
  }

  String _fmtTooltip(double v) {
    if (v.abs() >= 1000000) {
      final neg = v < 0 ? '-' : '';
      return '$neg${_displayCurrency.symbol}${(v.abs() / 1000000).toStringAsFixed(2)}M';
    }
    return _displayCurrency.format(v);
  }
}

// ── Data model ───────────────────────────────────────────────────────────────

class _TrendPoint {
  final DateTime month;
  final double balance;
  final double cashFlow;

  const _TrendPoint({
    required this.month,
    required this.balance,
    required this.cashFlow,
  });

  String get monthShort => DateFormat('MMM').format(month);
}
