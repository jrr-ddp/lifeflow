import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:lifeflow/app/theme/lifeflow_theme.dart';

import '../../../core/widgets/card_kit.dart';
import '../../../core/widgets/currency_symbol.dart';
import '../../../core/widgets/motion.dart';
import '../../../data/models/currency_model.dart';
import '../dashboard_breakdown.dart';

/// Income / Expense card → this month's spending (or earnings) by
/// category: big total, one stacked colour bar, then a row per category.
/// Tapping a row (or "View all") calls [onOpen] with the category id
/// (null for all) after the sheet closes.
Future<void> showCategoryBreakdownSheet(
  BuildContext context, {
  required bool isIncome,
  required List<CategoryBreakdownRow> rows,
  required String currencyCode,
  required DateTime month,
  required Color Function(int categoryId) colorFor,
  required void Function(int? categoryId) onOpen,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    backgroundColor: LifeFlowScreenTheme.dashboard(context).card,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (sheetContext) => _BreakdownSheet(
      isIncome: isIncome,
      rows: rows,
      currencyCode: currencyCode,
      month: month,
      colorFor: colorFor,
      onOpen: (id) {
        Navigator.pop(sheetContext);
        onOpen(id);
      },
    ),
  );
}

class _BreakdownSheet extends StatelessWidget {
  final bool isIncome;
  final List<CategoryBreakdownRow> rows;
  final String currencyCode;
  final DateTime month;
  final Color Function(int categoryId) colorFor;
  final void Function(int? categoryId) onOpen;

  const _BreakdownSheet({
    required this.isIncome,
    required this.rows,
    required this.currencyCode,
    required this.month,
    required this.colorFor,
    required this.onOpen,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final tone = isIncome
        ? (isDark ? LifeFlowPalette.darkSuccess : LifeFlowPalette.lightSuccess)
        : (isDark ? LifeFlowPalette.darkDanger : LifeFlowPalette.lightDanger);
    final total = rows.fold<double>(0, (s, r) => s + r.amount);
    final curr = Currencies.fromCode(currencyCode);
    final label = isIncome ? 'income' : 'expenses';

    return ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.8,
      ),
      child: SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // ── Header + total
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 0),
              child: Row(
                children: [
                  CardIconTile(
                    icon: isIncome
                        ? Icons.south_west_rounded
                        : Icons.north_east_rounded,
                    color: tone,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          isIncome
                              ? 'Income by category'
                              : 'Spending by category',
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        Text(
                          '${DateFormat('MMMM y').format(month)} · $currencyCode',
                          style: theme.textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  CurrencySymbol(
                    currencyCode,
                    size: 22,
                    color: tone,
                    fontWeight: FontWeight.w800,
                  ),
                  const SizedBox(width: 6),
                  Flexible(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: CountUp(
                        value: total,
                        builder: (context, v) => Text(
                          curr.format(v, showSymbol: false),
                          style: TextStyle(
                            color: tone,
                            fontSize: 30,
                            fontWeight: FontWeight.w800,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    '${rows.length} ${rows.length == 1 ? 'category' : 'categories'}',
                    style: theme.textTheme.bodySmall,
                  ),
                ],
              ),
            ),
            if (rows.isNotEmpty)
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 4),
                child: _StackedBar(rows: rows, colorFor: colorFor),
              ),

            // ── Rows
            if (rows.isEmpty)
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
                child: Row(
                  children: [
                    Icon(
                      Icons.inbox_outlined,
                      color: theme.textTheme.bodySmall?.color,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'No $label recorded this month in $currencyCode.',
                        style: theme.textTheme.bodyMedium,
                      ),
                    ),
                  ],
                ),
              )
            else
              Flexible(
                child: ListView(
                  shrinkWrap: true,
                  padding: const EdgeInsets.fromLTRB(8, 8, 8, 8),
                  children: [
                    for (final (i, row) in rows.indexed)
                      EntranceMotion(
                        index: i.clamp(0, 6),
                        style: EntranceStyle.soft,
                        child: _CategoryRow(
                          row: row,
                          color: colorFor(row.categoryId),
                          currencyCode: currencyCode,
                          onTap: () => onOpen(row.categoryId),
                        ),
                      ),
                  ],
                ),
              ),

            // ── View all
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
              child: OutlinedButton.icon(
                onPressed: () {
                  HapticFeedback.lightImpact();
                  onOpen(null);
                },
                style: OutlinedButton.styleFrom(
                  foregroundColor: tone,
                  side: BorderSide(color: tone.withValues(alpha: 0.4)),
                  minimumSize: const Size.fromHeight(46),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                icon: const Icon(Icons.list_alt_rounded),
                label: Text(
                  'View all $label in Money',
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// All categories as one bar split by share; grows in from the left.
class _StackedBar extends StatelessWidget {
  final List<CategoryBreakdownRow> rows;
  final Color Function(int) colorFor;

  const _StackedBar({required this.rows, required this.colorFor});

  @override
  Widget build(BuildContext context) {
    return GrowIn(
      builder: (context, p) => TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: p),
        duration: LifeFlowMotion.enabled(context)
            ? const Duration(milliseconds: 900)
            : Duration.zero,
        curve: Curves.easeOutCubic,
        builder: (context, t, _) => ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: SizedBox(
            height: 12,
            child: Align(
              alignment: Alignment.centerLeft,
              child: FractionallySizedBox(
                widthFactor: t.clamp(0.0, 1.0),
                child: Row(
                  children: [
                    for (final r in rows)
                      if (r.fraction > 0)
                        Expanded(
                          flex: (r.fraction * 1000).round().clamp(1, 1000),
                          child: Container(
                            margin: const EdgeInsets.only(right: 1.5),
                            color: colorFor(r.categoryId),
                          ),
                        ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _CategoryRow extends StatelessWidget {
  final CategoryBreakdownRow row;
  final Color color;
  final String currencyCode;
  final VoidCallback onTap;

  const _CategoryRow({
    required this.row,
    required this.color,
    required this.currencyCode,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final curr = Currencies.fromCode(currencyCode);
    final pct = (row.fraction * 100).round();
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: () {
        HapticFeedback.lightImpact();
        onTap();
      },
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 10, 8, 10),
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(11),
              ),
              alignment: Alignment.center,
              child: Text(
                '$pct%',
                style: TextStyle(
                  color: color,
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          row.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      CurrencySymbol(
                        currencyCode,
                        size: 12,
                        color: theme.colorScheme.onSurface,
                        fontWeight: FontWeight.w800,
                      ),
                      const SizedBox(width: 3),
                      Text(
                        curr.format(row.amount, showSymbol: false),
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                          fontFeatures: [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: GrowIn(
                      builder: (context, p) => TweenAnimationBuilder<double>(
                        tween: Tween(
                          begin: 0,
                          end: row.fraction.clamp(0.0, 1.0) * p,
                        ),
                        duration: LifeFlowMotion.enabled(context)
                            ? const Duration(milliseconds: 800)
                            : Duration.zero,
                        curve: Curves.easeOutCubic,
                        builder: (context, v, _) => LinearProgressIndicator(
                          value: v,
                          minHeight: 5,
                          color: color,
                          backgroundColor: color.withValues(alpha: 0.12),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 4),
            Icon(
              Icons.chevron_right_rounded,
              size: 20,
              color: theme.textTheme.bodySmall?.color,
            ),
          ],
        ),
      ),
    );
  }
}
