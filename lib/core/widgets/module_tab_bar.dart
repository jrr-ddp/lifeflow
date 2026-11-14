import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lifeflow/app/theme/lifeflow_theme.dart';

/// One tab of a [ModuleTabBar].
class ModuleTab {
  final IconData icon;
  final String label;

  /// Small number bubble (hidden when null or 0).
  final int? count;

  /// Bubble / selected colour for this tab (defaults to the brand blue).
  final Color? color;

  const ModuleTab({
    required this.icon,
    required this.label,
    this.count,
    this.color,
  });
}

/// Tabs for a module's top bar: a rounded track where the chosen tab sits
/// on a raised pill that slides with the swipe. Works with a normal
/// [TabController], so swiping the pages still moves it.
class ModuleTabBar extends StatelessWidget implements PreferredSizeWidget {
  final TabController controller;
  final List<ModuleTab> tabs;

  const ModuleTabBar({super.key, required this.controller, required this.tabs});

  static const double _height = 58;

  @override
  Size get preferredSize => const Size.fromHeight(_height + 10);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final brand = LifeFlowPalette.brandEndOf(context);

    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 2, 12, 8),
      child: Container(
        height: _height,
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: brand.withValues(alpha: isDark ? 0.10 : 0.06),
          borderRadius: BorderRadius.circular(18),
        ),
        child: LayoutBuilder(
          builder: (context, c) {
            final w = c.maxWidth / tabs.length;
            return AnimatedBuilder(
              animation: controller.animation ?? controller,
              builder: (context, _) {
                final pos =
                    controller.animation?.value ?? controller.index.toDouble();
                final current = pos.round().clamp(0, tabs.length - 1);
                final accent = tabs[current].color ?? brand;
                return Stack(
                  children: [
                    // Sliding pill follows the swipe.
                    Positioned(
                      left: w * pos,
                      top: 0,
                      bottom: 0,
                      width: w,
                      child: Container(
                        decoration: BoxDecoration(
                          color: isDark
                              ? Color.lerp(
                                  theme.colorScheme.surface,
                                  accent,
                                  0.28,
                                )
                              : Colors.white,
                          borderRadius: BorderRadius.circular(14),
                          boxShadow: [
                            BoxShadow(
                              color: accent.withValues(
                                alpha: isDark ? 0.25 : 0.16,
                              ),
                              blurRadius: 10,
                              offset: const Offset(0, 3),
                            ),
                          ],
                        ),
                      ),
                    ),
                    Row(
                      children: [
                        for (final (i, tab) in tabs.indexed)
                          Expanded(
                            child: _TabCell(
                              tab: tab,
                              // 1 when this tab is fully selected, fading
                              // as the swipe moves away from it.
                              selected: (1 - (pos - i).abs()).clamp(0.0, 1.0),
                              accent: tab.color ?? brand,
                              onTap: () {
                                if (controller.index == i) return;
                                HapticFeedback.selectionClick();
                                controller.animateTo(i);
                              },
                            ),
                          ),
                      ],
                    ),
                  ],
                );
              },
            );
          },
        ),
      ),
    );
  }
}

class _TabCell extends StatelessWidget {
  final ModuleTab tab;
  final double selected;
  final Color accent;
  final VoidCallback onTap;

  const _TabCell({
    required this.tab,
    required this.selected,
    required this.accent,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodySmall?.color ?? Colors.grey;
    final color = Color.lerp(muted, accent, selected)!;
    final count = tab.count ?? 0;

    return Semantics(
      button: true,
      selected: selected > 0.5,
      label: count > 0 ? '${tab.label}, $count' : tab.label,
      excludeSemantics: true,
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Icon(tab.icon, size: 21, color: color),
                    if (count > 0)
                      Positioned(
                        right: -14,
                        top: -6,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 5,
                            vertical: 1,
                          ),
                          constraints: const BoxConstraints(minWidth: 18),
                          decoration: BoxDecoration(
                            color: accent,
                            borderRadius: BorderRadius.circular(99),
                            border: Border.all(
                              color: theme.colorScheme.surface,
                              width: 1.5,
                            ),
                          ),
                          child: Text(
                            count > 99 ? '99+' : '$count',
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 9.5,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 3),
                Text(
                  tab.label,
                  maxLines: 1,
                  style: TextStyle(
                    fontSize: 11.5,
                    color: color,
                    fontWeight: selected > 0.5
                        ? FontWeight.w800
                        : FontWeight.w600,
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
