import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:lifeflow/app/theme/lifeflow_theme.dart';

import '../../../core/widgets/card_kit.dart';
import '../../../core/widgets/currency_symbol.dart';
import '../../../core/widgets/motion.dart';
import '../../../data/models/currency_model.dart';

/// One currency's month: income, expense and what is left.
class CurrencyMonth {
  final String code;
  final double income;
  final double expense;

  const CurrencyMonth(this.code, this.income, this.expense);

  double get balance => income - expense;
}

/// Every currency used this month, default currency first, then by how
/// much money moved in it.
List<CurrencyMonth> currencyMonths({
  required Map<String, double> income,
  required Map<String, double> expense,
  required String defaultCode,
}) {
  final list = [
    for (final code in {...income.keys, ...expense.keys})
      CurrencyMonth(code, income[code] ?? 0, expense[code] ?? 0),
  ];
  list.sort((a, b) {
    if (a.code == defaultCode) return -1;
    if (b.code == defaultCode) return 1;
    return (b.income + b.expense).compareTo(a.income + a.expense);
  });
  return list;
}

/// Round currency mark (symbol on a tinted circle).
class CurrencyAvatar extends StatelessWidget {
  final String code;
  final Color color;
  final double size;
  final Color? ring;

  const CurrencyAvatar({
    super.key,
    required this.code,
    required this.color,
    this.size = 30,
    this.ring,
  });

  @override
  Widget build(BuildContext context) {
    final card = Theme.of(context).colorScheme.surface;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: Color.alphaBlend(color.withValues(alpha: 0.16), card),
        border: Border.all(color: ring ?? card, width: 2),
      ),
      child: Center(
        child: CurrencySymbol(
          code,
          size: size * 0.45,
          color: color,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}

/// Under the cash-flow card when money moved in other currencies too:
/// overlapping currency marks, "Also in USD, EUR" and a View pill.
class MoreCurrenciesButton extends StatelessWidget {
  final List<String> codes;
  final LifeFlowScreenColors colors;
  final VoidCallback onTap;

  const MoreCurrenciesButton({
    super.key,
    required this.codes,
    required this.colors,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final accent = LifeFlowPalette.brandEndOf(context);
    final shown = codes.take(3).toList();
    final names = codes.length <= 3
        ? codes.join(', ')
        : '${codes.take(2).join(', ')} +${codes.length - 2}';

    return Pressable(
      child: Material(
        color: colors.card,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(LifeFlowTheme.radius),
          side: BorderSide(color: theme.dividerColor),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () {
            HapticFeedback.lightImpact();
            onTap();
          },
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 10, 10, 10),
            child: Row(
              children: [
                SizedBox(
                  width: 30.0 + (shown.length - 1) * 18,
                  height: 30,
                  child: Stack(
                    children: [
                      for (final (i, code) in shown.indexed)
                        Positioned(
                          left: i * 18.0,
                          child: CurrencyAvatar(
                            code: code,
                            color: accent,
                            ring: colors.card,
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Also in $names',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        'Each currency is kept separate',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: accent.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(99),
                  ),
                  child: Text(
                    'View',
                    style: TextStyle(
                      color: accent,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Bottom sheet: one card per currency with income, expense and balance.
Future<void> showCurrencyBreakdownSheet(
  BuildContext context, {
  required List<CurrencyMonth> currencies,
  required DateTime month,
  required String defaultCode,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    backgroundColor: LifeFlowScreenTheme.dashboard(context).body,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (sheetContext) {
      final theme = Theme.of(sheetContext);
      return ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(sheetContext).height * 0.8,
        ),
        child: SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 12, 4),
                child: Row(
                  children: [
                    CardIconTile(
                      icon: Icons.currency_exchange_rounded,
                      color: LifeFlowPalette.brandEndOf(sheetContext),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Money by currency',
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          Text(
                            '${DateFormat('MMMM y').format(month)} · '
                            '${currencies.length} currencies',
                            style: theme.textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: 'Close',
                      icon: const Icon(Icons.close_rounded),
                      onPressed: () => Navigator.pop(sheetContext),
                    ),
                  ],
                ),
              ),
              Flexible(
                child: ListView(
                  shrinkWrap: true,
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                  children: staggeredEntrances([
                    for (final c in currencies)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: _CurrencyCard(
                          month: c,
                          isDefault: c.code == defaultCode,
                        ),
                      ),
                  ], style: EntranceStyle.soft),
                ),
              ),
            ],
          ),
        ),
      );
    },
  );
}

class _CurrencyCard extends StatelessWidget {
  final CurrencyMonth month;
  final bool isDefault;

  const _CurrencyCard({required this.month, required this.isDefault});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final success = isDark
        ? LifeFlowPalette.darkSuccess
        : LifeFlowPalette.lightSuccess;
    final danger = isDark
        ? LifeFlowPalette.darkDanger
        : LifeFlowPalette.lightDanger;
    final warning = isDark
        ? LifeFlowPalette.darkWarning
        : LifeFlowPalette.lightWarning;
    final accent = LifeFlowPalette.brandEndOf(context);
    final curr = Currencies.fromCode(month.code);
    String fmt(double v) =>
        '${v < 0 ? '−' : ''}${curr.format(v.abs(), showSymbol: false)}';

    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
      decoration: lifeCardDecoration(
        context,
        LifeFlowScreenTheme.dashboard(context).card,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              CurrencyAvatar(code: month.code, color: accent, size: 36),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      curr.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(month.code, style: theme.textTheme.bodySmall),
                  ],
                ),
              ),
              if (isDefault)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: accent.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(99),
                  ),
                  child: Text(
                    'Default',
                    style: TextStyle(
                      color: accent,
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          StatTiles(
            tiles: [
              StatTile('Income', fmt(month.income), success),
              StatTile('Expense', fmt(month.expense), danger),
              StatTile(
                'Balance',
                fmt(month.balance),
                month.balance >= 0 ? success : danger,
              ),
            ],
          ),
          if (month.income == 0 && month.expense > 0) ...[
            const SizedBox(height: 10),
            Row(
              children: [
                Icon(Icons.info_outline_rounded, size: 15, color: warning),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    'Spending only — no income in ${month.code} this month',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: warning,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
