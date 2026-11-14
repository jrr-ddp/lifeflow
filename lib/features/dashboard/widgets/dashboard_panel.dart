import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:lifeflow/app/theme/lifeflow_theme.dart';

import '../../../core/widgets/card_kit.dart';
import '../../../core/widgets/currency_symbol.dart';
import '../../../core/widgets/motion.dart';
import '../../../data/models/asset.dart';
import '../../../data/models/bill.dart';
import '../../../data/models/currency_model.dart';
import '../../../data/models/service_record.dart';
import '../../services/add_edit_asset_screen.dart' show AssetBadge;
import '../../services/service_actions.dart' show StatusPill;
import '../../services/service_status.dart';

/// One dashboard list (bills, tasks, services) as a single card: a header
/// with a coloured icon, count and "See all", then rows split by thin
/// lines. Rows slide in one after another. Long lists show the first
/// [collapsedCount] rows with a "Show N more" button.
class DashboardPanel extends StatefulWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final Color color;
  final LifeFlowScreenColors colors;
  final List<Widget> rows;

  /// Shown instead of [rows] when there are none.
  final Widget empty;
  final VoidCallback? onSeeAll;

  /// Rows shown before "Show more".
  final int collapsedCount;

  const DashboardPanel({
    super.key,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.color,
    required this.colors,
    required this.rows,
    required this.empty,
    this.onSeeAll,
    this.collapsedCount = 3,
  });

  @override
  State<DashboardPanel> createState() => _DashboardPanelState();
}

class _DashboardPanelState extends State<DashboardPanel> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final rows = widget.rows;
    final color = widget.color;
    final hidden = rows.length - widget.collapsedCount;
    final visible = _expanded || hidden <= 0
        ? rows
        : rows.take(widget.collapsedCount).toList();

    return Container(
      decoration: lifeCardDecoration(context, widget.colors.card),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          CardHeader(
            icon: widget.icon,
            color: color,
            title: widget.title,
            subtitle: widget.subtitle,
            badge: rows.isEmpty
                ? null
                : _CountBubble(count: rows.length, color: color),
            trailing: widget.onSeeAll == null
                ? null
                : TextButton(
                    onPressed: () {
                      HapticFeedback.lightImpact();
                      widget.onSeeAll!();
                    },
                    style: TextButton.styleFrom(
                      foregroundColor: color,
                      visualDensity: VisualDensity.compact,
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'See all',
                          style: TextStyle(fontWeight: FontWeight.w800),
                        ),
                        Icon(Icons.chevron_right_rounded, size: 18),
                      ],
                    ),
                  ),
          ),
          // ── Rows ─────────────────────────────────────────────────
          if (rows.isEmpty)
            widget.empty
          else
            AnimatedSize(
              duration: const Duration(milliseconds: 280),
              curve: Curves.easeOutCubic,
              alignment: Alignment.topCenter,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final (i, row) in visible.indexed) ...[
                    if (i > 0)
                      Divider(
                        height: 1,
                        indent: 66,
                        endIndent: 14,
                        color: theme.dividerColor.withValues(alpha: 0.7),
                      ),
                    EntranceMotion(
                      index: i < widget.collapsedCount
                          ? i + 1
                          : i - widget.collapsedCount,
                      style: i < widget.collapsedCount
                          ? EntranceStyle.fromRight
                          : EntranceStyle.soft,
                      child: row,
                    ),
                  ],
                ],
              ),
            ),
          if (hidden > 0)
            _ShowMoreButton(
              expanded: _expanded,
              hidden: hidden,
              color: color,
              onTap: () => setState(() => _expanded = !_expanded),
            ),
          const SizedBox(height: 6),
        ],
      ),
    );
  }
}

/// "Show 4 more ⌄" / "Show less ⌃" under a long panel.
class _ShowMoreButton extends StatelessWidget {
  final bool expanded;
  final int hidden;
  final Color color;
  final VoidCallback onTap;

  const _ShowMoreButton({
    required this.expanded,
    required this.hidden,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 4, 12, 0),
      child: Material(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: () {
            HapticFeedback.selectionClick();
            onTap();
          },
          child: SizedBox(
            height: 38,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  expanded ? 'Show less' : 'Show $hidden more',
                  style: TextStyle(
                    color: color,
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(width: 4),
                AnimatedRotation(
                  turns: expanded ? 0.5 : 0,
                  duration: const Duration(milliseconds: 250),
                  child: Icon(
                    Icons.expand_more_rounded,
                    size: 20,
                    color: color,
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

class _CountBubble extends StatelessWidget {
  final int count;
  final Color color;

  const _CountBubble({required this.count, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 1),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(99),
      ),
      child: Text(
        '$count',
        style: TextStyle(
          color: color,
          fontSize: 12,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}

/// Friendly "nothing here" line inside a [DashboardPanel], with an
/// optional action such as "Add bill".
class DashboardEmptyRow extends StatelessWidget {
  final IconData icon;
  final String text;
  final Color color;
  final String? actionLabel;
  final VoidCallback? onAction;

  const DashboardEmptyRow({
    super.key,
    required this.icon,
    required this.text,
    required this.color,
    this.actionLabel,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 6, 8, 4),
      child: Row(
        children: [
          SizedBox(
            width: 40,
            child: Icon(icon, size: 26, color: color.withValues(alpha: 0.55)),
          ),
          const SizedBox(width: 12),
          Expanded(child: Text(text, style: theme.textTheme.bodyMedium)),
          if (actionLabel != null && onAction != null)
            TextButton.icon(
              onPressed: () {
                HapticFeedback.lightImpact();
                onAction!();
              },
              style: TextButton.styleFrom(
                foregroundColor: color,
                visualDensity: VisualDensity.compact,
              ),
              icon: const Icon(Icons.add_rounded, size: 18),
              label: Text(
                actionLabel!,
                style: const TextStyle(fontWeight: FontWeight.w800),
              ),
            ),
        ],
      ),
    );
  }
}

/// How a due date reads on the dashboard, and how urgent it is.
enum DueTone { overdue, today, soon, later }

/// "Overdue by 2 days", "Due today", "Due tomorrow", "Due in 5 days" —
/// counted in calendar days, so 23:00 tonight and 01:00 tomorrow differ by
/// one day.
(String, DueTone) dueLabel(DateTime due, DateTime now) {
  final d = DateTime(
    due.year,
    due.month,
    due.day,
  ).difference(DateTime(now.year, now.month, now.day)).inDays;
  if (d < 0) {
    return ('Overdue by ${-d} day${d == -1 ? '' : 's'}', DueTone.overdue);
  }
  if (d == 0) return ('Due today', DueTone.today);
  if (d == 1) return ('Due tomorrow', DueTone.soon);
  return ('Due in $d days', d <= 3 ? DueTone.soon : DueTone.later);
}

Color _dueColor(BuildContext context, DueTone tone) {
  final isDark = Theme.of(context).brightness == Brightness.dark;
  return switch (tone) {
    DueTone.overdue =>
      isDark ? LifeFlowPalette.darkDanger : LifeFlowPalette.lightDanger,
    DueTone.today || DueTone.soon =>
      isDark ? LifeFlowPalette.darkWarning : LifeFlowPalette.lightWarning,
    DueTone.later =>
      Theme.of(context).textTheme.bodySmall?.color ?? Colors.grey,
  };
}

/// Shared row layout: leading widget, title + subtitle, trailing widget.
class _PanelRow extends StatelessWidget {
  final Widget leading;
  final String title;
  final Widget subtitle;
  final Widget? trailing;
  final VoidCallback? onTap;

  const _PanelRow({
    required this.leading,
    required this.title,
    required this.subtitle,
    this.trailing,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap == null
            ? null
            : () {
                HapticFeedback.lightImpact();
                onTap!();
              },
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 10, 12, 10),
          child: Row(
            children: [
              leading,
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 3),
                    subtitle,
                  ],
                ),
              ),
              if (trailing != null) ...[const SizedBox(width: 10), trailing!],
            ],
          ),
        ),
      ),
    );
  }
}

/// Calendar-page tile: big day number with the month under it.
class _DateTile extends StatelessWidget {
  final DateTime date;
  final Color color;

  const _DateTile({required this.date, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 40,
      height: 44,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.30)),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            '${date.day}',
            style: TextStyle(
              color: color,
              fontSize: 17,
              height: 1.0,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            DateFormat('MMM').format(date).toUpperCase(),
            style: TextStyle(
              color: color,
              fontSize: 9.5,
              height: 1.0,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.5,
            ),
          ),
        ],
      ),
    );
  }
}

/// A bill: date tile, name, "Due in 3 days" and the amount.
class DashboardBillRow extends StatelessWidget {
  final Bill bill;
  final DateTime now;
  final VoidCallback? onTap;

  const DashboardBillRow({
    super.key,
    required this.bill,
    required this.now,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final (label, tone) = dueLabel(bill.nextDueDate, now);
    final toneColor = _dueColor(context, tone);
    final tileColor = tone == DueTone.later
        ? LifeFlowPalette.brandEndOf(context)
        : toneColor;
    final curr = Currencies.fromCode(bill.currency);
    final amountColor = tone == DueTone.overdue
        ? toneColor
        : theme.colorScheme.onSurface;

    return _PanelRow(
      onTap: onTap,
      leading: _DateTile(date: bill.nextDueDate, color: tileColor),
      title: bill.name,
      subtitle: Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: theme.textTheme.bodySmall?.copyWith(
          color: toneColor,
          fontWeight: tone == DueTone.later ? null : FontWeight.w700,
        ),
      ),
      trailing: ConstrainedBox(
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
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A service: the asset's type badge, service name, asset name and a
/// status pill.
class DashboardServiceRow extends StatelessWidget {
  final ServiceRecord service;
  final Asset? asset;
  final String assetName;
  final DateTime now;
  final VoidCallback? onTap;

  const DashboardServiceRow({
    super.key,
    required this.service,
    required this.asset,
    required this.assetName,
    required this.now,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final status = ServiceStatus.of(service, today: now);
    return _PanelRow(
      onTap: onTap,
      leading: AssetBadge(group: asset?.group ?? AssetGroup.other, size: 40),
      title: service.serviceType,
      subtitle: Text(
        assetName,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: theme.textTheme.bodySmall,
      ),
      trailing: StatusPill(status: status),
    );
  }
}
