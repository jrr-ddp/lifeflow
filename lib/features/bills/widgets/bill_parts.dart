import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:lifeflow/app/theme/lifeflow_theme.dart';

import '../../../core/widgets/card_kit.dart';
import '../../../core/widgets/currency_symbol.dart';
import '../../../core/widgets/motion.dart';
import '../../../data/models/bill.dart';
import '../../../data/models/currency_model.dart';
import '../bill_schedule.dart';

// ─── Helpers ────────────────────────────────────────────────────────────

/// Full name of a bill's repeat ("Every 3 months").
String billRecurrenceName(BillRecurrence r) {
  switch (r) {
    case BillRecurrence.oneTime:
      return 'One-time';
    case BillRecurrence.monthly:
      return 'Monthly';
    case BillRecurrence.everyTwoMonths:
      return 'Every 2 months';
    case BillRecurrence.everyThreeMonths:
      return 'Every 3 months';
    case BillRecurrence.everyFourMonths:
      return 'Every 4 months';
    case BillRecurrence.everySixMonths:
      return 'Every 6 months';
    case BillRecurrence.yearly:
      return 'Yearly';
  }
}

/// Short chip label for the repeat ("Quarterly").
String billRecurrenceShort(BillRecurrence r) {
  switch (r) {
    case BillRecurrence.oneTime:
      return 'Once';
    case BillRecurrence.monthly:
      return 'Monthly';
    case BillRecurrence.everyTwoMonths:
      return '2 months';
    case BillRecurrence.everyThreeMonths:
      return 'Quarterly';
    case BillRecurrence.everyFourMonths:
      return '4 months';
    case BillRecurrence.everySixMonths:
      return '6 months';
    case BillRecurrence.yearly:
      return 'Yearly';
  }
}

/// Common bill names offered as one-tap chips on the bill form.
const kBillNameSuggestions = [
  'Rent',
  'Electricity',
  'Water',
  'Internet',
  'Mobile',
  'Credit card',
  'Insurance',
  'School fees',
  'Netflix',
];

DateTime _day(DateTime d) => DateTime(d.year, d.month, d.day);

/// Whole days from [now] to [date] (negative when late).
int billDaysUntil(DateTime date, DateTime now) =>
    _day(date).difference(_day(now)).inDays;

/// How urgent a bill looks in the list.
enum BillTone { calm, soon, late, paid }

Color billToneColor(BuildContext context, BillTone tone) {
  final isDark = Theme.of(context).brightness == Brightness.dark;
  switch (tone) {
    case BillTone.calm:
      return Theme.of(context).textTheme.bodySmall?.color ?? Colors.grey;
    case BillTone.soon:
      return isDark
          ? LifeFlowPalette.darkWarning
          : LifeFlowPalette.lightWarning;
    case BillTone.late:
      return isDark ? LifeFlowPalette.darkDanger : LifeFlowPalette.lightDanger;
    case BillTone.paid:
      return isDark
          ? LifeFlowPalette.darkSuccess
          : LifeFlowPalette.lightSuccess;
  }
}

/// The small status text on a bill row: "Today", "In 3 days", "5 days
/// late", "Paid 12 Nov" — and how urgent it is.
(String, BillTone) billDueLabel(Bill bill, DateTime now) {
  if (bill.status == BillStatus.paid) {
    final paid = bill.lastPaidAt;
    return (
      paid == null ? 'Paid' : 'Paid ${DateFormat('d MMM').format(paid)}',
      BillTone.paid,
    );
  }
  final days = billDaysUntil(bill.nextDueDate, now);
  if (days < 0) {
    final late = -days;
    return ('$late ${late == 1 ? 'day' : 'days'} late', BillTone.late);
  }
  if (days == 0) return ('Due today', BillTone.soon);
  if (days == 1) return ('Tomorrow', BillTone.soon);
  if (days <= 3) return ('In $days days', BillTone.soon);
  if (days <= 14) return ('In $days days', BillTone.calm);
  return (DateFormat('d MMM').format(bill.nextDueDate), BillTone.calm);
}

/// Upcoming bills in date sections: Today, Tomorrow, This week, Later
/// this month, then one section per month. Input should be soonest first.
List<(String, List<Bill>)> groupUpcomingBills(List<Bill> bills, DateTime now) {
  final out = <(String, List<Bill>)>[];
  String keyFor(Bill b) {
    final days = billDaysUntil(b.nextDueDate, now);
    final d = b.nextDueDate;
    if (days <= 0) return 'Today';
    if (days == 1) return 'Tomorrow';
    if (days <= 7) return 'This week';
    if (d.year == now.year && d.month == now.month) return 'Later this month';
    return d.year == now.year
        ? DateFormat('MMMM').format(d)
        : DateFormat('MMMM y').format(d);
  }

  for (final b in bills) {
    final key = keyFor(b);
    if (out.isNotEmpty && out.last.$1 == key) {
      out.last.$2.add(b);
    } else {
      out.add((key, [b]));
    }
  }
  return out;
}

/// Overdue bills split into "Late this week" and "Late for longer".
List<(String, List<Bill>)> groupOverdueBills(List<Bill> bills, DateTime now) {
  final recent = <Bill>[];
  final older = <Bill>[];
  for (final b in bills) {
    (-billDaysUntil(b.nextDueDate, now) <= 7 ? recent : older).add(b);
  }
  return [
    if (recent.isNotEmpty) ('Late this week', recent),
    if (older.isNotEmpty) ('Late for longer', older),
  ];
}

/// Paid bills by the month they were paid ("November 2026").
List<(String, List<Bill>)> groupPaidBills(List<Bill> bills) {
  final out = <(String, List<Bill>)>[];
  for (final b in bills) {
    final paid = b.lastPaidAt;
    final key = paid == null ? 'Earlier' : DateFormat('MMMM y').format(paid);
    if (out.isNotEmpty && out.last.$1 == key) {
      out.last.$2.add(b);
    } else {
      out.add((key, [b]));
    }
  }
  return out;
}

/// Sum of [bills] in [currencyCode] (other currencies are left out).
double billsTotal(Iterable<Bill> bills, String currencyCode) => bills
    .where((b) => b.currency == currencyCode)
    .fold<double>(0, (s, b) => s + b.amount);

/// Roughly what one bill costs per month (0 for one-time bills).
double billPerMonth(double amount, BillRecurrence r) {
  final months = recurrenceMonths(r);
  return months == 0 ? 0 : amount / months;
}

// ─── Widgets ────────────────────────────────────────────────────────────

/// Compact card at the top of each Bills tab: a label, the total counting
/// up, a few facts on the right and one optional "next up" line.
class BillsHero extends StatelessWidget {
  final String label;
  final double total;
  final String currencyCode;
  final Color tone;
  final List<String> facts;
  final IconData? footerIcon;
  final String? footer;
  final LifeFlowScreenColors colors;

  const BillsHero({
    super.key,
    required this.label,
    required this.total,
    required this.currencyCode,
    required this.tone,
    required this.facts,
    required this.colors,
    this.footer,
    this.footerIcon,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final curr = Currencies.fromCode(currencyCode);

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
              label.toUpperCase(),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.bodySmall?.copyWith(
                fontWeight: FontWeight.w800,
                letterSpacing: 0.8,
                fontSize: 11,
              ),
            ),
            const SizedBox(height: 2),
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
                    facts.join('\n'),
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
            if (footer != null) ...[
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: tone.withValues(alpha: isDark ? 0.14 : 0.08),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  children: [
                    Icon(
                      footerIcon ?? Icons.arrow_forward_rounded,
                      size: 14,
                      color: tone,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        footer!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: theme.textTheme.bodyMedium?.color,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// One section of bills as a card: title and section total on top, rows
/// split by thin lines.
class BillGroupCard extends StatelessWidget {
  final String title;
  final List<Bill> bills;
  final Widget Function(Bill b) rowBuilder;
  final Color? totalColor;
  final LifeFlowScreenColors colors;

  const BillGroupCard({
    super.key,
    required this.title,
    required this.bills,
    required this.rowBuilder,
    required this.colors,
    this.totalColor,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final codes = bills.map((b) => b.currency).toSet();
    final total = codes.length == 1
        ? Currencies.fromCode(
            codes.first,
          ).format(billsTotal(bills, codes.first))
        : null;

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
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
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
                      color: totalColor,
                    ),
                  ),
              ],
            ),
          ),
          for (final (i, b) in bills.indexed) ...[
            if (i > 0)
              Divider(
                height: 1,
                indent: 66,
                endIndent: 14,
                color: theme.dividerColor.withValues(alpha: 0.7),
              ),
            rowBuilder(b),
          ],
          const SizedBox(height: 4),
        ],
      ),
    );
  }
}

/// Small rounded status pill ("In 3 days", "Paid 12 Nov").
class BillStatusPill extends StatelessWidget {
  final String text;
  final Color color;
  final bool strong;

  const BillStatusPill({
    super.key,
    required this.text,
    required this.color,
    this.strong = true,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: strong ? (isDark ? 0.2 : 0.13) : 0.08),
        borderRadius: BorderRadius.circular(99),
      ),
      child: Text(
        text,
        maxLines: 1,
        style: TextStyle(
          color: color,
          fontSize: 10.5,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}

/// A bill row: category icon in its own colour, name, category · repeat,
/// account dot; amount and due pill on the right; a round Pay button for
/// bills still to pay.
class BillRow extends StatelessWidget {
  final Bill bill;
  final String categoryName;
  final IconData categoryIcon;
  final Color categoryColor;
  final String? accountName;
  final Color? accountColor;
  final bool showCurrencyCode;
  final DateTime now;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;
  final VoidCallback? onPay;
  final Color background;

  const BillRow({
    super.key,
    required this.bill,
    required this.categoryName,
    required this.categoryIcon,
    required this.categoryColor,
    required this.now,
    required this.onTap,
    required this.background,
    this.accountName,
    this.accountColor,
    this.showCurrencyCode = false,
    this.onLongPress,
    this.onPay,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final (dueText, dueTone) = billDueLabel(bill, now);
    final dueColor = billToneColor(context, dueTone);
    final amountColor = dueTone == BillTone.late
        ? dueColor
        : dueTone == BillTone.paid
        ? dueColor
        : theme.textTheme.titleMedium?.color;
    final curr = Currencies.fromCode(bill.currency);
    final recurring = bill.recurrence != BillRecurrence.oneTime;

    // Solid background so the swipe-to-delete layer stays hidden.
    return Material(
      color: background,
      child: InkWell(
        onTap: onTap,
        onLongPress: onLongPress,
        child: Padding(
          padding: EdgeInsets.fromLTRB(14, 10, onPay == null ? 14 : 8, 10),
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
                    Text(
                      bill.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 1),
                    Row(
                      children: [
                        if (recurring) ...[
                          Icon(
                            Icons.autorenew_rounded,
                            size: 12,
                            color: theme.textTheme.bodySmall?.color,
                          ),
                          const SizedBox(width: 3),
                        ],
                        Flexible(
                          child: Text(
                            [
                              categoryName,
                              // A payment row in the Paid tab says which
                              // due date it paid ("for 10 Sep").
                              if (recurring && bill.status == BillStatus.paid)
                                'for ${DateFormat('d MMM y').format(bill.nextDueDate)}'
                              else if (recurring)
                                billRecurrenceShort(bill.recurrence),
                            ].join(' · '),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.bodySmall,
                          ),
                        ),
                      ],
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
                                color: accountColor ?? categoryColor,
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
                    constraints: const BoxConstraints(maxWidth: 120),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerRight,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          CurrencySymbol(
                            bill.currency,
                            size: 13,
                            color: amountColor,
                            fontWeight: FontWeight.w800,
                          ),
                          const SizedBox(width: 3),
                          Text(
                            curr.format(bill.amount, showSymbol: false),
                            style: TextStyle(
                              color: amountColor,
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
                      bill.currency,
                      style: theme.textTheme.bodySmall?.copyWith(
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  const SizedBox(height: 4),
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 110),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerRight,
                      child: BillStatusPill(
                        text: dueText,
                        color: dueColor,
                        strong: dueTone != BillTone.calm,
                      ),
                    ),
                  ),
                ],
              ),
              if (onPay != null) ...[
                const SizedBox(width: 6),
                _PayButton(
                  color: dueTone == BillTone.late
                      ? dueColor
                      : billToneColor(context, BillTone.paid),
                  onTap: onPay!,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Round outlined tick that marks a bill as paid.
class _PayButton extends StatelessWidget {
  final Color color;
  final VoidCallback onTap;

  const _PayButton({required this.color, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Mark paid',
      excludeSemantics: true,
      child: Pressable(
        pressedScale: 0.88,
        child: InkResponse(
          radius: 24,
          onTap: () {
            HapticFeedback.mediumImpact();
            onTap();
          },
          child: SizedBox(
            width: 40,
            height: 40,
            child: Center(
              child: Container(
                width: 30,
                height: 30,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: color.withValues(alpha: 0.7),
                    width: 2,
                  ),
                ),
                child: Icon(Icons.check_rounded, size: 17, color: color),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Top of a bill's details pop-up: icon, name, big amount, status pill.
class BillDetailHero extends StatelessWidget {
  final Bill bill;
  final IconData categoryIcon;
  final Color categoryColor;
  final DateTime now;

  const BillDetailHero({
    super.key,
    required this.bill,
    required this.categoryIcon,
    required this.categoryColor,
    required this.now,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final (dueText, dueTone) = billDueLabel(bill, now);
    final dueColor = billToneColor(context, dueTone);
    final tone = dueTone == BillTone.calm
        ? (theme.textTheme.titleLarge?.color ?? Colors.black)
        : dueColor;
    final curr = Currencies.fromCode(bill.currency);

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
          bill.name,
          textAlign: TextAlign.center,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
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
              CurrencySymbol(
                bill.currency,
                size: 24,
                color: tone,
                fontWeight: FontWeight.w800,
              ),
              const SizedBox(width: 6),
              Text(
                curr.format(bill.amount, showSymbol: false),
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
        const SizedBox(height: 6),
        BillStatusPill(
          text: bill.status == BillStatus.paid
              ? dueText
              : dueTone == BillTone.late
              ? dueText
              : '$dueText · ${DateFormat('EEE, d MMM').format(bill.nextDueDate)}',
          color: dueColor,
        ),
      ],
    );
  }
}

/// Friendly message when a Bills tab has nothing to show.
class BillsEmptyState extends StatelessWidget {
  final IconData icon;
  final Color tone;
  final String title;
  final String message;
  final VoidCallback? onAdd;

  const BillsEmptyState({
    super.key,
    required this.icon,
    required this.tone,
    required this.title,
    required this.message,
    this.onAdd,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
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
              child: Icon(icon, size: 36, color: tone),
            ),
          ),
          const SizedBox(height: 14),
          Text(
            title,
            textAlign: TextAlign.center,
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            message,
            textAlign: TextAlign.center,
            style: theme.textTheme.bodySmall,
          ),
          if (onAdd != null) ...[
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: onAdd,
              icon: const Icon(Icons.add_rounded),
              label: const Text('Add bill'),
            ),
          ],
        ],
      ),
    );
  }
}

/// Live preview at the top of the bill form: how the bill will look, when
/// it is due and roughly what it costs a month.
class BillPreviewCard extends StatelessWidget {
  final String name;
  final double amount;
  final String currency;
  final BillRecurrence recurrence;
  final DateTime dueDate;
  final String? categoryName;
  final IconData categoryIcon;
  final Color categoryColor;
  final LifeFlowScreenColors colors;

  const BillPreviewCard({
    super.key,
    required this.name,
    required this.amount,
    required this.currency,
    required this.recurrence,
    required this.dueDate,
    required this.categoryName,
    required this.categoryIcon,
    required this.categoryColor,
    required this.colors,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final tone = billToneColor(context, BillTone.soon);
    final curr = Currencies.fromCode(currency);
    final perMonth = billPerMonth(amount, recurrence);
    final showPerMonth =
        amount > 0 &&
        recurrence != BillRecurrence.oneTime &&
        recurrence != BillRecurrence.monthly;
    final days = billDaysUntil(dueDate, DateTime.now());
    final dueIn = days < 0
        ? '${-days} ${days == -1 ? 'day' : 'days'} ago'
        : days == 0
        ? 'today'
        : days == 1
        ? 'tomorrow'
        : 'in $days days';

    return Container(
      decoration: lifeCardDecoration(context, colors.card),
      clipBehavior: Clip.antiAlias,
      child: Container(
        padding: const EdgeInsets.fromLTRB(14, 14, 14, 12),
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
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'PREVIEW',
              style: theme.textTheme.bodySmall?.copyWith(
                fontWeight: FontWeight.w800,
                letterSpacing: 1.1,
                fontSize: 11,
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                AnimatedContainer(
                  duration: const Duration(milliseconds: 250),
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: categoryColor.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(13),
                  ),
                  child: Icon(categoryIcon, color: categoryColor, size: 22),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        name.isEmpty ? 'Bill name' : name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                          color: name.isEmpty
                              ? theme.textTheme.bodySmall?.color
                              : null,
                        ),
                      ),
                      Text(
                        [
                          ?categoryName,
                          billRecurrenceName(recurrence),
                        ].join(' · '),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 130),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerRight,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        CurrencySymbol(
                          currency,
                          size: 15,
                          fontWeight: FontWeight.w800,
                        ),
                        const SizedBox(width: 3),
                        Text(
                          curr.format(amount, showSymbol: false),
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                _Pill(
                  icon: Icons.event_rounded,
                  text: 'Due ${DateFormat('d MMM y').format(dueDate)} · $dueIn',
                ),
                if (showPerMonth)
                  _Pill(
                    icon: Icons.calendar_view_month_rounded,
                    text: 'About ${curr.format(perMonth)} a month',
                  ),
                if (recurrence != BillRecurrence.oneTime)
                  _Pill(
                    icon: Icons.autorenew_rounded,
                    // The next 3 dates, so a wrong repeat is easy to spot.
                    text:
                        'Then ${upcomingBillDueDates(dueDate, recurrence).map((d) => DateFormat('d MMM y').format(d)).join(', ')}',
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  final IconData icon;
  final String text;

  const _Pill({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: theme.colorScheme.onSurface.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(99),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: theme.textTheme.bodySmall?.color),
          const SizedBox(width: 5),
          Flexible(
            child: Text(
              text,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.bodySmall?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
