import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:lifeflow/app/theme/lifeflow_theme.dart';

import '../../../core/widgets/card_kit.dart';
import '../../../core/widgets/motion.dart';

/// How far [month] is from the current month, in words.
String monthDistanceLabel(DateTime month, DateTime now) {
  final diff = (month.year - now.year) * 12 + month.month - now.month;
  if (diff == 0) return 'This month';
  if (diff == -1) return 'Last month';
  if (diff == 1) return 'Next month';
  if (diff < 0) return '${-diff} months ago';
  return 'In $diff months';
}

/// Dashboard month bar: ‹ previous, the month (tap to pick), next ›.
/// The month name slides in from the side you moved to.
class MonthSwitcher extends StatefulWidget {
  final DateTime month;
  final ValueChanged<DateTime> onChanged;
  final LifeFlowScreenColors colors;

  const MonthSwitcher({
    super.key,
    required this.month,
    required this.onChanged,
    required this.colors,
  });

  @override
  State<MonthSwitcher> createState() => _MonthSwitcherState();
}

class _MonthSwitcherState extends State<MonthSwitcher> {
  /// +1 when moving forward in time, -1 backwards (sets slide direction).
  int _direction = 1;

  @override
  void didUpdateWidget(MonthSwitcher old) {
    super.didUpdateWidget(old);
    if (old.month != widget.month) {
      _direction = widget.month.isAfter(old.month) ? 1 : -1;
    }
  }

  void _go(int delta) {
    HapticFeedback.lightImpact();
    widget.onChanged(DateTime(widget.month.year, widget.month.month + delta));
  }

  Future<void> _pick() async {
    HapticFeedback.lightImpact();
    final picked = await showMonthPickerSheet(context, widget.month);
    if (picked != null) widget.onChanged(picked);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final accent = LifeFlowPalette.brandEndOf(context);
    final now = DateTime.now();
    final isCurrent =
        widget.month.year == now.year && widget.month.month == now.month;
    final motion = LifeFlowMotion.enabled(context);

    return Container(
      constraints: const BoxConstraints(minHeight: 60),
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
      decoration: lifeCardDecoration(context, widget.colors.card),
      child: Row(
        children: [
          _ArrowButton(
            icon: Icons.chevron_left_rounded,
            tooltip: 'Previous month',
            color: accent,
            onTap: () => _go(-1),
          ),
          Expanded(
            child: Semantics(
              button: true,
              label:
                  'Choose month, ${DateFormat('MMMM y').format(widget.month)}',
              excludeSemantics: true,
              child: InkWell(
                borderRadius: BorderRadius.circular(12),
                onTap: _pick,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.calendar_month_rounded, size: 20, color: accent),
                    const SizedBox(width: 8),
                    Flexible(
                      child: ClipRect(
                        child: AnimatedSwitcher(
                          duration: motion
                              ? const Duration(milliseconds: 300)
                              : Duration.zero,
                          switchInCurve: Curves.easeOutCubic,
                          switchOutCurve: Curves.easeInCubic,
                          transitionBuilder: (child, animation) {
                            final incoming =
                                child.key == ValueKey(widget.month);
                            final dx = (incoming ? 0.6 : -0.6) * _direction;
                            return FadeTransition(
                              opacity: animation,
                              child: SlideTransition(
                                position: Tween<Offset>(
                                  begin: Offset(dx, 0),
                                  end: Offset.zero,
                                ).animate(animation),
                                child: child,
                              ),
                            );
                          },
                          child: Column(
                            key: ValueKey(widget.month),
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                DateFormat('MMMM y').format(widget.month),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              Text(
                                monthDistanceLabel(widget.month, now),
                                maxLines: 1,
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: isCurrent ? accent : null,
                                  fontWeight: isCurrent
                                      ? FontWeight.w700
                                      : null,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    Icon(
                      Icons.expand_more_rounded,
                      size: 18,
                      color: theme.textTheme.bodySmall?.color,
                    ),
                  ],
                ),
              ),
            ),
          ),
          // Jump back to the current month when looking elsewhere.
          AnimatedSize(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOut,
            child: isCurrent
                ? const SizedBox.shrink()
                : Padding(
                    padding: const EdgeInsets.only(right: 2),
                    child: _ArrowButton(
                      icon: Icons.today_rounded,
                      tooltip: 'Back to this month',
                      color: accent,
                      onTap: () {
                        HapticFeedback.lightImpact();
                        widget.onChanged(DateTime(now.year, now.month));
                      },
                    ),
                  ),
          ),
          _ArrowButton(
            icon: Icons.chevron_right_rounded,
            tooltip: 'Next month',
            color: accent,
            onTap: () => _go(1),
          ),
        ],
      ),
    );
  }
}

class _ArrowButton extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final Color color;
  final VoidCallback onTap;

  const _ArrowButton({
    required this.icon,
    required this.tooltip,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Tooltip(
      message: tooltip,
      child: Material(
        color: color.withValues(alpha: isDark ? 0.16 : 0.09),
        shape: const CircleBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: SizedBox(
            width: 40,
            height: 40,
            child: Icon(icon, color: color, size: 24),
          ),
        ),
      ),
    );
  }
}

/// Bottom sheet to choose a month: year with arrows, then a 4 × 3 grid.
/// Tapping a month chooses it straight away.
Future<DateTime?> showMonthPickerSheet(BuildContext context, DateTime initial) {
  return showModalBottomSheet<DateTime>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    backgroundColor: LifeFlowScreenTheme.dashboard(context).card,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (_) => _MonthPickerSheet(initial: initial),
  );
}

class _MonthPickerSheet extends StatefulWidget {
  final DateTime initial;

  const _MonthPickerSheet({required this.initial});

  @override
  State<_MonthPickerSheet> createState() => _MonthPickerSheetState();
}

class _MonthPickerSheetState extends State<_MonthPickerSheet> {
  late int _year = widget.initial.year;
  int _direction = 1;

  void _changeYear(int delta) {
    HapticFeedback.selectionClick();
    setState(() {
      _direction = delta;
      _year += delta;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final accent = LifeFlowPalette.brandEndOf(context);
    final now = DateTime.now();
    final motion = LifeFlowMotion.enabled(context);

    return SafeArea(
      child: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  const CardIconTile(
                    icon: Icons.calendar_month_rounded,
                    color: Color(0xFF3B82F6),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Choose a month',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: () {
                      HapticFeedback.mediumImpact();
                      Navigator.pop(context, DateTime(now.year, now.month));
                    },
                    child: const Text('This month'),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              // Year switcher
              Row(
                children: [
                  _ArrowButton(
                    icon: Icons.chevron_left_rounded,
                    tooltip: 'Previous year',
                    color: accent,
                    onTap: () => _changeYear(-1),
                  ),
                  Expanded(
                    child: Center(
                      child: AnimatedSwitcher(
                        duration: motion
                            ? const Duration(milliseconds: 250)
                            : Duration.zero,
                        transitionBuilder: (child, a) => FadeTransition(
                          opacity: a,
                          child: SlideTransition(
                            position: Tween<Offset>(
                              begin: Offset(
                                (child.key == ValueKey(_year) ? 0.5 : -0.5) *
                                    _direction,
                                0,
                              ),
                              end: Offset.zero,
                            ).animate(a),
                            child: child,
                          ),
                        ),
                        child: Text(
                          '$_year',
                          key: ValueKey(_year),
                          style: theme.textTheme.headlineSmall?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ),
                  ),
                  _ArrowButton(
                    icon: Icons.chevron_right_rounded,
                    tooltip: 'Next year',
                    color: accent,
                    onTap: () => _changeYear(1),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              GridView.count(
                crossAxisCount: 4,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                mainAxisSpacing: 8,
                crossAxisSpacing: 8,
                childAspectRatio: 1.6,
                children: [
                  for (var m = 1; m <= 12; m++)
                    _MonthCell(
                      label: DateFormat('MMM').format(DateTime(_year, m)),
                      selected:
                          _year == widget.initial.year &&
                          m == widget.initial.month,
                      current: _year == now.year && m == now.month,
                      accent: accent,
                      onTap: () {
                        HapticFeedback.mediumImpact();
                        Navigator.pop(context, DateTime(_year, m));
                      },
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

class _MonthCell extends StatelessWidget {
  final String label;
  final bool selected;
  final bool current;
  final Color accent;
  final VoidCallback onTap;

  const _MonthCell({
    required this.label,
    required this.selected,
    required this.current,
    required this.accent,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: onTap,
          child: Ink(
            decoration: BoxDecoration(
              gradient: selected
                  ? LifeFlowPalette.brandGradientOf(context)
                  : null,
              color: selected ? null : accent.withValues(alpha: 0.06),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: selected
                    ? Colors.transparent
                    : current
                    ? accent
                    : theme.dividerColor,
                width: current && !selected ? 1.5 : 1,
              ),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: selected || current
                        ? FontWeight.w800
                        : FontWeight.w600,
                    color: selected
                        ? Colors.white
                        : current
                        ? accent
                        : theme.colorScheme.onSurface,
                  ),
                ),
                if (current)
                  Container(
                    margin: const EdgeInsets.only(top: 3),
                    width: 4,
                    height: 4,
                    decoration: BoxDecoration(
                      color: selected ? Colors.white : accent,
                      shape: BoxShape.circle,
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
