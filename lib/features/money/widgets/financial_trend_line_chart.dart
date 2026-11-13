import 'package:lifeflow/core/widgets/motion.dart';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:lifeflow/app/theme/lifeflow_theme.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';
import 'package:lifeflow/services/currency_service.dart';
import 'package:lifeflow/data/models/currency_model.dart';
import 'monthly_comparison_bar_chart.dart';

class FinancialTrendLineChart extends StatefulWidget {
  final List<MonthlyComparisonData> allData;
  final DateTime selectedMonth;
  final List<String>? availableCurrencies;

  const FinancialTrendLineChart({
    super.key,
    required this.allData,
    required this.selectedMonth,
    this.availableCurrencies,
  });

  @override
  State<FinancialTrendLineChart> createState() =>
      _FinancialTrendLineChartState();
}

class _FinancialTrendLineChartState extends State<FinancialTrendLineChart> {
  String _range = '6M';
  String _dataFilter = 'Both';
  String? _currency;
  int _touchedIdx = -1;

  Currency get _displayCurrency =>
      Currencies.fromCode(_currency ?? CurrencyService.instance.code);

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final balanceColor = isDark
        ? const Color(0xFF4FC3F7)
        : const Color(0xFF1E88E5);
    final cashFlowColor = isDark
        ? const Color(0xFFFFB74D)
        : const Color(0xFFF57C00);
    final textColor = isDark ? Colors.white : Colors.black87;
    final gridColor = isDark ? Colors.white24 : Colors.black12;
    final cardBg = isDark ? const Color(0xFF182537) : const Color(0xFFF8F7F4);
    // The summary strip sits inside the dashboard's translucent glass card
    // now, so it can't use a flat opaque fill like cardBg (that painted as
    // a mismatched solid box on top of the glass tint) — give it the same
    // glass treatment as the filter chips instead.
    final stripBg = _chipAccent.withValues(alpha: isDark ? 0.10 : 0.06);
    final stripBorder = _chipAccent.withValues(alpha: isDark ? 0.22 : 0.14);

    final chartPoints = _getChartData();
    final hasData =
        chartPoints.isNotEmpty &&
        chartPoints.any((p) => p.balance != 0 || p.cashFlow != 0);

    final currencies =
        widget.availableCurrencies ?? [CurrencyService.instance.code];
    final showCurrencyFilter = currencies.length > 1;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Header + legend
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 10),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  'Financial Trends',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: textColor,
                  ),
                ),
              ),
              if (hasData) ...[
                if (_dataFilter != 'Cash Flow')
                  _legendLine('Balance', balanceColor),
                if (_dataFilter == 'Both') const SizedBox(width: 12),
                if (_dataFilter != 'Balance')
                  _legendLine('Cash Flow', cashFlowColor),
              ],
            ],
          ),
        ),

        // Filters
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  _filterChip(
                    value: _range,
                    items: ['3M', '6M', 'YTD', '12M', '2Y'],
                    onChanged: (v) => setState(() => _range = v!),
                    isDark: isDark,
                  ),
                  _filterChip(
                    value: _dataFilter,
                    items: ['Both', 'Balance', 'Cash Flow'],
                    onChanged: (v) => setState(() {
                      _dataFilter = v!;
                      _touchedIdx = -1;
                    }),
                    isDark: isDark,
                  ),
                ],
              ),
              if (showCurrencyFilter) ...[
                const SizedBox(height: 6),
                _currencyChip(
                  currencies: currencies,
                  selected: _currency,
                  onChanged: (v) => setState(() => _currency = v),
                  isDark: isDark,
                ),
              ],
            ],
          ),
        ),

        const SizedBox(height: 12),

        // Chart or empty state
        if (!hasData)
          SizedBox(
            height: 200,
            child: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.show_chart, size: 44, color: Colors.grey[400]),
                  const SizedBox(height: 10),
                  Text(
                    'No data for selected period',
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
              // Lines rise from zero the first time; later changes animate.
              child: GrowIn(
                builder: (context, grow) => LineChart(
                  _buildChartData(
                    chartPoints,
                    balanceColor,
                    cashFlowColor,
                    textColor,
                    gridColor,
                    cardBg,
                    grow,
                  ),
                  duration: LifeFlowMotion.chartDuration,
                  curve: LifeFlowMotion.curve,
                ),
              ),
            ),
          ),

        // Summary strip
        if (hasData)
          _buildSummaryStrip(
            chartPoints,
            balanceColor,
            cashFlowColor,
            textColor,
            stripBg,
            stripBorder,
          ),

        const SizedBox(height: 16),
      ],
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

  Widget _buildSummaryStrip(
    List<_TrendPoint> pts,
    Color balanceColor,
    Color cashFlowColor,
    Color textColor,
    Color stripBg,
    Color stripBorder,
  ) {
    if (pts.isEmpty) return const SizedBox.shrink();
    final current = _touchedIdx >= 0 && _touchedIdx < pts.length
        ? pts[_touchedIdx]
        : pts.last;
    final prev = () {
      if (_touchedIdx > 0 && _touchedIdx < pts.length) {
        return pts[_touchedIdx - 1];
      }
      if (pts.length >= 2) return pts[pts.length - 2];
      return null;
    }();

    final showBalance = _dataFilter != 'Cash Flow';
    final showCashFlow = _dataFilter != 'Balance';

    return Container(
      margin: const EdgeInsets.fromLTRB(16, 6, 16, 0),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        color: stripBg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: stripBorder),
      ),
      child: Row(
        children: [
          if (showBalance)
            Expanded(
              child: _summaryCol(
                label: 'Balance',
                value: current.balance,
                prevValue: prev?.balance,
                color: balanceColor,
                textColor: textColor,
              ),
            ),
          if (showBalance && showCashFlow)
            Container(
              width: 1,
              height: 36,
              color: textColor.withValues(alpha: 0.1),
            ),
          if (showCashFlow)
            Expanded(
              child: _summaryCol(
                label: 'Net Cash Flow',
                value: current.cashFlow,
                prevValue: prev?.cashFlow,
                color: cashFlowColor,
                textColor: textColor,
              ),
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
    required Color textColor,
  }) {
    final pctChange = (prevValue != null && prevValue != 0)
        ? ((value - prevValue) / prevValue.abs() * 100)
        : null;
    final pctUp = pctChange == null || pctChange >= 0;

    return Column(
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
            _fmtTooltip(value),
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: value >= 0 ? color : const Color(0xFFE85555),
            ),
          ),
        ),
        if (pctChange != null) ...[
          const SizedBox(height: 2),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                pctUp ? Icons.arrow_upward : Icons.arrow_downward,
                size: 9,
                color: pctUp
                    ? const Color(0xFF2DB88D)
                    : const Color(0xFFE85555),
              ),
              const SizedBox(width: 2),
              Text(
                '${pctChange.abs().toStringAsFixed(1)}% from prev',
                style: TextStyle(
                  fontSize: 9,
                  color: pctUp
                      ? const Color(0xFF2DB88D)
                      : const Color(0xFFE85555),
                ),
              ),
            ],
          ),
        ],
      ],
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
      _currency == null ? d.income : (d.incomeByCode[_currency] ?? 0);

  double _getExpense(MonthlyComparisonData d) =>
      _currency == null ? d.expense : (d.expenseByCode[_currency] ?? 0);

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

  // ── Sub-widgets ──────────────────────────────────────────────────────────────

  Widget _legendLine(String label, Color color) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Container(
        width: 16,
        height: 2.5,
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(2),
        ),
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

  Widget _currencyChip({
    required List<String> currencies,
    required String? selected,
    required ValueChanged<String?> onChanged,
    required bool isDark,
  }) {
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

    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 160),
      child: Container(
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
            isExpanded: true,
            icon: Icon(
              Icons.arrow_drop_down,
              size: 16,
              color: isDark ? Colors.white38 : Colors.black38,
            ),
            dropdownColor: isDark ? const Color(0xFF182537) : Colors.white,
            selectedItemBuilder: (_) {
              final allOptions = ['__all__', ...currencies];
              return allOptions.map<Widget>((code) {
                if (code == '__all__') {
                  return Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      'All',
                      overflow: TextOverflow.ellipsis,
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
      ),
    );
  }

  Widget _currencyRow(String code, bool isDark, {bool compact = false}) {
    final curr = Currencies.fromCode(code);
    final isDefault = code == CurrencyService.instance.code;

    final iconWidget = curr.pngAsset != null
        ? Image.asset(
            curr.pngAsset!,
            width: compact ? 12 : 14,
            height: compact ? 12 : 14,
            color: isDark ? Colors.white70 : Colors.black87,
            colorBlendMode: BlendMode.srcIn,
          )
        : Text(
            curr.symbol,
            style: TextStyle(
              fontSize: compact ? 11 : 13,
              fontWeight: FontWeight.bold,
              color: isDark ? Colors.white : Colors.black87,
            ),
          );

    if (compact) {
      // Inside isExpanded DropdownButton — use Flexible so text never overflows
      return Row(
        children: [
          iconWidget,
          const SizedBox(width: 4),
          Flexible(
            child: Text(
              curr.code,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: isDark ? Colors.white : Colors.black87,
              ),
            ),
          ),
        ],
      );
    }

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        iconWidget,
        const SizedBox(width: 4),
        Text(
          curr.code,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w500,
            color: isDark ? Colors.white : Colors.black87,
          ),
        ),
        if (isDefault) ...[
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
