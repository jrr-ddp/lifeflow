import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lifeflow/app/theme/lifeflow_theme.dart';

/// Shared pieces for the dashboard's cards (panels and chart cards) so they
/// all look like one family: same surface, header, filter controls and
/// stat tiles.

/// Card surface: theme card colour, thin border, soft shadow.
BoxDecoration lifeCardDecoration(BuildContext context, Color cardColor) {
  final theme = Theme.of(context);
  final isDark = theme.brightness == Brightness.dark;
  return BoxDecoration(
    color: cardColor,
    borderRadius: BorderRadius.circular(LifeFlowTheme.radius),
    border: Border.all(color: theme.dividerColor),
    boxShadow: [
      BoxShadow(
        color: Colors.black.withValues(alpha: isDark ? 0.14 : 0.05),
        blurRadius: 18,
        offset: const Offset(0, 8),
      ),
    ],
  );
}

/// Gradient icon tile used at the top-left of every card.
class CardIconTile extends StatelessWidget {
  final IconData icon;
  final Color color;
  final double size;

  const CardIconTile({
    super.key,
    required this.icon,
    required this.color,
    this.size = 36,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color.lerp(color, Colors.white, 0.12)!,
            Color.lerp(color, Colors.black, 0.18)!,
          ],
        ),
        borderRadius: BorderRadius.circular(size * 0.31),
        boxShadow: [
          BoxShadow(
            color: color.withValues(alpha: 0.30),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Icon(icon, color: Colors.white, size: size * 0.53),
    );
  }
}

/// Header row: icon tile, title (+ optional badge), subtitle, trailing.
/// Paints a soft wash of [color] fading downwards.
class CardHeader extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String title;
  final String? subtitle;
  final Widget? badge;
  final Widget? trailing;

  const CardHeader({
    super.key,
    required this.icon,
    required this.color,
    required this.title,
    this.subtitle,
    this.badge,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            color.withValues(alpha: isDark ? 0.14 : 0.08),
            color.withValues(alpha: 0),
          ],
        ),
      ),
      padding: const EdgeInsets.fromLTRB(14, 12, 6, 10),
      child: Row(
        children: [
          CardIconTile(icon: icon, color: color),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    if (badge != null) ...[const SizedBox(width: 8), badge!],
                  ],
                ),
                if (subtitle != null)
                  Text(
                    subtitle!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall,
                  ),
              ],
            ),
          ),
          ?trailing,
        ],
      ),
    );
  }
}

/// A row of options in a rounded track; the chosen one sits on a raised
/// pill that slides between options.
class SegmentedPills<T> extends StatelessWidget {
  final List<(T, String)> options;
  final T selected;
  final ValueChanged<T> onChanged;
  final Color accent;

  const SegmentedPills({
    super.key,
    required this.options,
    required this.selected,
    required this.onChanged,
    required this.accent,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final index = options.indexWhere((o) => o.$1 == selected);
    return Container(
      height: 34,
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: accent.withValues(alpha: isDark ? 0.12 : 0.07),
        borderRadius: BorderRadius.circular(12),
      ),
      child: LayoutBuilder(
        builder: (context, c) {
          final w = c.maxWidth / options.length;
          return Stack(
            children: [
              AnimatedPositioned(
                duration: const Duration(milliseconds: 260),
                curve: Curves.easeOutCubic,
                left: w * (index < 0 ? 0 : index),
                top: 0,
                bottom: 0,
                width: w,
                child: AnimatedOpacity(
                  duration: const Duration(milliseconds: 150),
                  opacity: index < 0 ? 0 : 1,
                  child: Container(
                    decoration: BoxDecoration(
                      color: isDark
                          ? Color.lerp(theme.colorScheme.surface, accent, 0.35)
                          : Colors.white,
                      borderRadius: BorderRadius.circular(9),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(
                            alpha: isDark ? 0.25 : 0.08,
                          ),
                          blurRadius: 6,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              Row(
                children: [
                  for (final (value, label) in options)
                    Expanded(
                      child: Semantics(
                        button: true,
                        selected: value == selected,
                        child: InkWell(
                          borderRadius: BorderRadius.circular(9),
                          onTap: () {
                            if (value == selected) return;
                            HapticFeedback.selectionClick();
                            onChanged(value);
                          },
                          child: Center(
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 4,
                                ),
                                child: AnimatedDefaultTextStyle(
                                  duration: const Duration(milliseconds: 200),
                                  style: TextStyle(
                                    fontFamily:
                                        theme.textTheme.bodySmall?.fontFamily,
                                    fontSize: 12.5,
                                    fontWeight: value == selected
                                        ? FontWeight.w800
                                        : FontWeight.w600,
                                    color: value == selected
                                        ? accent
                                        : theme.textTheme.bodySmall?.color,
                                  ),
                                  child: Text(label, maxLines: 1),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ],
          );
        },
      ),
    );
  }
}

/// A compact pill that opens a menu of choices (year, type, currency).
class ChoicePill<T> extends StatelessWidget {
  final T value;
  final List<T> values;
  final Widget Function(T value, {required bool inMenu}) labelOf;
  final ValueChanged<T> onChanged;
  final Color accent;
  final IconData? icon;
  final String tooltip;

  const ChoicePill({
    super.key,
    required this.value,
    required this.values,
    required this.labelOf,
    required this.onChanged,
    required this.accent,
    required this.tooltip,
    this.icon,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    return PopupMenuButton<T>(
      tooltip: tooltip,
      initialValue: value,
      position: PopupMenuPosition.under,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      onSelected: (v) {
        HapticFeedback.selectionClick();
        onChanged(v);
      },
      itemBuilder: (_) => [
        for (final v in values)
          PopupMenuItem<T>(
            value: v,
            height: 40,
            child: Row(
              children: [
                Expanded(child: labelOf(v, inMenu: true)),
                if (v == value)
                  Icon(Icons.check_rounded, size: 18, color: accent),
              ],
            ),
          ),
      ],
      child: Container(
        height: 32,
        padding: const EdgeInsets.only(left: 10, right: 6),
        decoration: BoxDecoration(
          color: accent.withValues(alpha: isDark ? 0.14 : 0.08),
          borderRadius: BorderRadius.circular(99),
          border: Border.all(
            color: accent.withValues(alpha: isDark ? 0.30 : 0.20),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(icon, size: 14, color: accent),
              const SizedBox(width: 5),
            ],
            DefaultTextStyle.merge(
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: theme.colorScheme.onSurface,
              ),
              child: labelOf(value, inMenu: false),
            ),
            Icon(Icons.expand_more_rounded, size: 18, color: accent),
          ],
        ),
      ),
    );
  }
}

/// Legend entry that doubles as a show/hide switch for a chart series.
class LegendToggle extends StatelessWidget {
  final String label;
  final Color color;
  final bool on;
  final VoidCallback? onTap;

  /// Draw a short line instead of a dot (for line charts).
  final bool line;

  const LegendToggle({
    super.key,
    required this.label,
    required this.color,
    required this.on,
    this.onTap,
    this.line = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Semantics(
      button: true,
      toggled: on,
      label: '$label ${on ? 'shown' : 'hidden'}',
      excludeSemantics: true,
      child: InkWell(
        borderRadius: BorderRadius.circular(99),
        onTap: onTap == null
            ? null
            : () {
                HapticFeedback.selectionClick();
                onTap!();
              },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(
            color: on ? color.withValues(alpha: 0.12) : Colors.transparent,
            borderRadius: BorderRadius.circular(99),
            border: Border.all(
              color: on ? color.withValues(alpha: 0.35) : theme.dividerColor,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                width: line ? 14 : 8,
                height: line ? 3 : 8,
                decoration: BoxDecoration(
                  color: on ? color : theme.dividerColor,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              const SizedBox(width: 6),
              Text(
                label,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: on
                      ? theme.colorScheme.onSurface
                      : theme.textTheme.bodySmall?.color,
                  decoration: on ? null : TextDecoration.lineThrough,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// One figure in a [StatTiles] row.
class StatTile {
  final String label;
  final String value;
  final Color color;

  const StatTile(this.label, this.value, this.color);
}

/// Row of small figures (e.g. Income / Expense / Net) under a chart.
class StatTiles extends StatelessWidget {
  final List<StatTile> tiles;

  const StatTiles({super.key, required this.tiles});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      children: [
        for (final (i, t) in tiles.indexed) ...[
          if (i > 0) const SizedBox(width: 8),
          Expanded(
            child: Container(
              padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
              decoration: BoxDecoration(
                color: t.color.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(12),
                border: Border(left: BorderSide(color: t.color, width: 3)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    t.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall?.copyWith(fontSize: 11),
                  ),
                  const SizedBox(height: 2),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(
                      t.value,
                      maxLines: 1,
                      style: TextStyle(
                        color: t.color,
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }
}
