import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:lifeflow/app/theme/lifeflow_theme.dart';

import '../../../core/widgets/card_kit.dart';
import '../../../core/widgets/currency_symbol.dart';
import '../../../core/widgets/motion.dart';
import '../../../data/models/currency_model.dart';
import '../../../data/models/transaction.dart';
import '../../dashboard/dashboard_breakdown.dart';

/// Green for income, red for expenses.
Color moneyTypeColor(BuildContext context, TransactionType type) {
  final isDark = Theme.of(context).brightness == Brightness.dark;
  return type == TransactionType.income
      ? (isDark ? LifeFlowPalette.darkSuccess : LifeFlowPalette.lightSuccess)
      : (isDark ? LifeFlowPalette.darkDanger : LifeFlowPalette.lightDanger);
}

/// Transactions grouped by calendar day, keeping the list's order
/// (newest day first).
List<(DateTime, List<Transaction>)> groupTransactionsByDay(
  List<Transaction> list,
) {
  final groups = <(DateTime, List<Transaction>)>[];
  for (final t in list) {
    final day = DateTime(t.date.year, t.date.month, t.date.day);
    if (groups.isNotEmpty && groups.last.$1 == day) {
      groups.last.$2.add(t);
    } else {
      groups.add((day, [t]));
    }
  }
  return groups;
}

/// "Today", "Yesterday", or "Wed, 12 Nov".
String moneyDayLabel(DateTime day, DateTime now) {
  final today = DateTime(now.year, now.month, now.day);
  final diff = today.difference(day).inDays;
  if (diff == 0) return 'Today';
  if (diff == 1) return 'Yesterday';
  return DateFormat(
    day.year == now.year ? 'EEE, d MMM' : 'EEE, d MMM y',
  ).format(day);
}

/// Days of [month] that count for a daily average: up to today for the
/// current month, the whole month for past months, null for future ones.
int? daysSoFar(DateTime month, DateTime now) {
  final start = DateTime(month.year, month.month);
  final thisMonth = DateTime(now.year, now.month);
  if (start.isAfter(thisMonth)) return null;
  if (start == thisMonth) return now.day;
  return DateTime(month.year, month.month + 1, 0).day;
}

/// Top of the Expenses / Income list: the month's total (counts up),
/// how many entries and the daily average, and the biggest categories as
/// one coloured bar with labels.
class MoneyListHero extends StatelessWidget {
  final TransactionType type;
  final List<Transaction> transactions;
  final DateTime month;
  final String currencyCode;
  final Map<int, String> categoryNames;
  final Color Function(int categoryId) colorFor;
  final LifeFlowScreenColors colors;

  const MoneyListHero({
    super.key,
    required this.type,
    required this.transactions,
    required this.month,
    required this.currencyCode,
    required this.categoryNames,
    required this.colorFor,
    required this.colors,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final isIncome = type == TransactionType.income;
    final tone = moneyTypeColor(context, type);
    final curr = Currencies.fromCode(currencyCode);

    final rows = buildCategoryBreakdown(
      transactions: transactions,
      type: type,
      currencyCode: currencyCode,
      categoryNamesById: categoryNames,
    );
    final total = rows.fold<double>(0, (s, r) => s + r.amount);
    final count = transactions.where((t) => t.currency == currencyCode).length;
    final days = daysSoFar(month, DateTime.now());
    final perDay = days == null || days == 0 ? null : total / days;
    final top = rows.take(3).toList();

    return Container(
      decoration: lifeCardDecoration(context, colors.card),
      clipBehavior: Clip.antiAlias,
      child: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              tone.withValues(alpha: isDark ? 0.16 : 0.09),
              tone.withValues(alpha: 0),
            ],
          ),
        ),
        padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${isIncome ? 'EARNED' : 'SPENT'} IN '
              '${DateFormat('MMMM').format(month).toUpperCase()}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.bodySmall?.copyWith(
                fontWeight: FontWeight.w800,
                letterSpacing: 0.8,
                fontSize: 11,
              ),
            ),
            const SizedBox(height: 2),
            // Total on the left, count and daily average on the right.
            Row(
              children: [
                CurrencySymbol(
                  currencyCode,
                  size: 17,
                  color: tone,
                  fontWeight: FontWeight.w800,
                ),
                const SizedBox(width: 5),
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
                          fontSize: 23,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.4,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    [
                      '$count ${isIncome ? 'income' : (count == 1 ? 'expense' : 'expenses')}',
                      if (perDay != null && total > 0)
                        '~${curr.format(perDay)}/day',
                    ].join('\n'),
                    textAlign: TextAlign.right,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall?.copyWith(
                      fontSize: 11.5,
                      height: 1.3,
                    ),
                  ),
                ),
              ],
            ),
            if (top.isNotEmpty) ...[
              const SizedBox(height: 8),
              _CategoryShareBar(rows: rows, colorFor: colorFor),
              const SizedBox(height: 6),
              // One-line legend: never wraps onto a second row.
              Row(
                children: [
                  for (final (i, r) in top.indexed) ...[
                    if (i > 0) const SizedBox(width: 10),
                    Flexible(
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 7,
                            height: 7,
                            decoration: BoxDecoration(
                              color: colorFor(r.categoryId),
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 4),
                          Flexible(
                            child: Text(
                              '${r.name} ${(r.fraction * 100).round()}%',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.bodySmall?.copyWith(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _CategoryShareBar extends StatelessWidget {
  final List<CategoryBreakdownRow> rows;
  final Color Function(int) colorFor;

  const _CategoryShareBar({required this.rows, required this.colorFor});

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
          borderRadius: BorderRadius.circular(5),
          child: SizedBox(
            height: 6,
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

/// One day's transactions as a card: date label and day total on top,
/// rows split by thin lines.
class TransactionDayCard extends StatelessWidget {
  final DateTime day;
  final List<Transaction> transactions;
  final Widget Function(Transaction t) rowBuilder;
  final LifeFlowScreenColors colors;

  const TransactionDayCard({
    super.key,
    required this.day,
    required this.transactions,
    required this.rowBuilder,
    required this.colors,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final codes = transactions.map((t) => t.currency).toSet();
    final type = transactions.first.type;
    String? total;
    if (codes.length == 1) {
      final sum = transactions.fold<double>(0, (s, t) => s + t.amount);
      total = Currencies.fromCode(codes.first).format(sum);
    }

    return Container(
      decoration: lifeCardDecoration(context, colors.card),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 10, 14, 6),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    moneyDayLabel(day, DateTime.now()),
                    style: theme.textTheme.labelLarge?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                if (total != null)
                  Text(
                    total,
                    style: theme.textTheme.bodySmall?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: moneyTypeColor(
                        context,
                        type,
                      ).withValues(alpha: 0.85),
                    ),
                  ),
              ],
            ),
          ),
          for (final (i, t) in transactions.indexed) ...[
            if (i > 0)
              Divider(
                height: 1,
                indent: 66,
                endIndent: 14,
                color: theme.dividerColor.withValues(alpha: 0.7),
              ),
            rowBuilder(t),
          ],
          const SizedBox(height: 4),
        ],
      ),
    );
  }
}

/// A transaction row: category icon in its own colour, category name
/// (+N for splits), note and account under it, signed amount on the right.
class TransactionRow extends StatelessWidget {
  final Transaction transaction;
  final String categoryName;
  final IconData categoryIcon;
  final Color categoryColor;
  final String? accountName;
  final Color? accountColor;
  final bool showCurrencyCode;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;
  final Color background;

  const TransactionRow({
    super.key,
    required this.transaction,
    required this.categoryName,
    required this.categoryIcon,
    required this.categoryColor,
    required this.onTap,
    required this.background,
    this.accountName,
    this.accountColor,
    this.showCurrencyCode = false,
    this.onLongPress,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final t = transaction;
    final tone = moneyTypeColor(context, t.type);
    final curr = Currencies.fromCode(t.currency);
    final splits = t.categorySplits?.length ?? 0;
    final note = t.note?.trim();

    // Solid background so the swipe-to-delete layer stays hidden.
    return Material(
      color: background,
      child: InkWell(
        onTap: onTap,
        onLongPress: onLongPress,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: categoryColor.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(categoryIcon, color: categoryColor, size: 20),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            categoryName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        if (splits > 1) ...[
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 1,
                            ),
                            decoration: BoxDecoration(
                              color: categoryColor.withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(99),
                            ),
                            child: Text(
                              '+${splits - 1}',
                              style: TextStyle(
                                color: categoryColor,
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    if (note != null && note.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 1),
                        child: Text(
                          note,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodySmall,
                        ),
                      ),
                    if (accountName != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 3),
                        child: Row(
                          children: [
                            Container(
                              width: 7,
                              height: 7,
                              decoration: BoxDecoration(
                                color: accountColor ?? tone,
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 5),
                            Flexible(
                              child: Text(
                                accountName!,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.bodySmall?.copyWith(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                mainAxisSize: MainAxisSize.min,
                children: [
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 130),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerRight,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            t.type == TransactionType.income ? '+' : '−',
                            style: TextStyle(
                              color: tone,
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(width: 2),
                          CurrencySymbol(
                            t.currency,
                            size: 13,
                            color: tone,
                            fontWeight: FontWeight.w800,
                          ),
                          const SizedBox(width: 3),
                          Text(
                            curr.format(t.amount, showSymbol: false),
                            style: TextStyle(
                              color: tone,
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  if (showCurrencyCode)
                    Text(
                      t.currency,
                      style: theme.textTheme.bodySmall?.copyWith(
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Amber card listing entries waiting for confirmation (e.g. recurring
/// income that is due), each with a Confirm button.
class PendingMoneyCard extends StatelessWidget {
  final List<Transaction> pending;
  final void Function(Transaction t) onConfirm;
  final LifeFlowScreenColors colors;

  const PendingMoneyCard({
    super.key,
    required this.pending,
    required this.onConfirm,
    required this.colors,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final amber = isDark
        ? LifeFlowPalette.darkWarning
        : LifeFlowPalette.lightWarning;

    return Container(
      decoration: lifeCardDecoration(context, colors.card),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          CardHeader(
            icon: Icons.pending_actions_rounded,
            color: amber,
            title: 'Waiting for you',
            subtitle: 'Confirm when the money really moved',
            badge: Container(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 1),
              decoration: BoxDecoration(
                color: amber.withValues(alpha: 0.16),
                borderRadius: BorderRadius.circular(99),
              ),
              child: Text(
                '${pending.length}',
                style: TextStyle(
                  color: amber,
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ),
          for (final (i, t) in pending.indexed) ...[
            if (i > 0)
              Divider(
                height: 1,
                indent: 14,
                endIndent: 14,
                color: theme.dividerColor.withValues(alpha: 0.7),
              ),
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 8, 10, 8),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          t.note?.isNotEmpty == true
                              ? t.note!
                              : (t.type == TransactionType.income
                                    ? 'Pending income'
                                    : 'Pending expense'),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Text(
                          'Expected ${DateFormat('d MMM').format(t.date)} · '
                          '${Currencies.fromCode(t.currency).format(t.amount)}',
                          style: theme.textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  FilledButton.tonal(
                    onPressed: () {
                      HapticFeedback.mediumImpact();
                      onConfirm(t);
                    },
                    style: FilledButton.styleFrom(
                      backgroundColor: amber.withValues(alpha: 0.16),
                      foregroundColor: amber,
                      minimumSize: const Size(0, 36),
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                    ),
                    child: const Text('Confirm'),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 4),
        ],
      ),
    );
  }
}

/// Friendly empty list with an Add button.
class MoneyEmptyState extends StatelessWidget {
  final TransactionType type;
  final String query;
  final VoidCallback onAdd;

  const MoneyEmptyState({
    super.key,
    required this.type,
    required this.query,
    required this.onAdd,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tone = moneyTypeColor(context, type);
    final isIncome = type == TransactionType.income;
    final searching = query.isNotEmpty;

    return Padding(
      padding: const EdgeInsets.all(28),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          EntranceMotion(
            style: EntranceStyle.pop,
            child: Container(
              width: 76,
              height: 76,
              decoration: BoxDecoration(
                color: tone.withValues(alpha: 0.12),
                shape: BoxShape.circle,
              ),
              child: Icon(
                searching
                    ? Icons.search_off_rounded
                    : (isIncome
                          ? Icons.savings_outlined
                          : Icons.receipt_long_outlined),
                size: 36,
                color: tone,
              ),
            ),
          ),
          const SizedBox(height: 14),
          Text(
            searching
                ? 'No results for "$query"'
                : (isIncome
                      ? 'No income this month'
                      : 'No expenses this month'),
            textAlign: TextAlign.center,
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            searching
                ? 'Try a category, a note or an amount.'
                : (isIncome
                      ? 'Add your salary or any money you received.'
                      : 'Add what you spent to see where it goes.'),
            textAlign: TextAlign.center,
            style: theme.textTheme.bodySmall,
          ),
          if (!searching) ...[
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: onAdd,
              icon: const Icon(Icons.add_rounded),
              label: Text(isIncome ? 'Add income' : 'Add expense'),
            ),
          ],
        ],
      ),
    );
  }
}

/// Top of the transaction details pop-up: category icon, name, date, and
/// the signed amount large in green / red.
class TransactionDetailHero extends StatelessWidget {
  final Transaction transaction;
  final String categoryName;
  final IconData categoryIcon;
  final Color categoryColor;

  const TransactionDetailHero({
    super.key,
    required this.transaction,
    required this.categoryName,
    required this.categoryIcon,
    required this.categoryColor,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final t = transaction;
    final tone = moneyTypeColor(context, t.type);
    final curr = Currencies.fromCode(t.currency);
    return Column(
      children: [
        Container(
          width: 64,
          height: 64,
          decoration: BoxDecoration(
            color: categoryColor.withValues(alpha: 0.15),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Icon(categoryIcon, color: categoryColor, size: 30),
        ),
        const SizedBox(height: 10),
        Text(
          categoryName,
          textAlign: TextAlign.center,
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 6),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                t.type == TransactionType.income ? '+' : '−',
                style: TextStyle(
                  color: tone,
                  fontSize: 30,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(width: 4),
              CurrencySymbol(
                t.currency,
                size: 24,
                color: tone,
                fontWeight: FontWeight.w800,
              ),
              const SizedBox(width: 6),
              Text(
                curr.format(t.amount, showSymbol: false),
                style: TextStyle(
                  color: tone,
                  fontSize: 32,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.5,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 4),
        Text(
          DateFormat('EEEE, d MMMM y').format(t.date),
          style: theme.textTheme.bodySmall,
        ),
      ],
    );
  }
}

/// A rounded box of label / value rows for detail pop-ups.
class DetailInfoCard extends StatelessWidget {
  final List<(IconData, String, String)> rows;

  const DetailInfoCard({super.key, required this.rows});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    return Container(
      decoration: BoxDecoration(
        color: theme.colorScheme.onSurface.withValues(
          alpha: isDark ? 0.05 : 0.03,
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: theme.dividerColor),
      ),
      child: Column(
        children: [
          for (final (i, (icon, label, value)) in rows.indexed) ...[
            if (i > 0)
              Divider(
                height: 1,
                indent: 48,
                color: theme.dividerColor.withValues(alpha: 0.7),
              ),
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(icon, size: 20, color: theme.textTheme.bodySmall?.color),
                  const SizedBox(width: 14),
                  SizedBox(
                    width: 84,
                    child: Text(label, style: theme.textTheme.bodySmall),
                  ),
                  Expanded(
                    child: Text(
                      value,
                      textAlign: TextAlign.right,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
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
}
