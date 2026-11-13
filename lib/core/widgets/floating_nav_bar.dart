import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../app/theme/lifeflow_theme.dart';
import 'motion.dart';

/// One tab of the [FloatingNavBar].
class FloatingNavItem {
  final IconData icon;
  final IconData selectedIcon;
  final String label;

  const FloatingNavItem({
    required this.icon,
    required this.selectedIcon,
    required this.label,
  });
}

/// The app's bottom navigation: a dark floating pill. The selected tab
/// shows its icon and name inside a white capsule that slides (with a small
/// bounce) to the tab you tap; the other tabs show icons only.
class FloatingNavBar extends StatelessWidget {
  final List<FloatingNavItem> items;
  final int selectedIndex;
  final ValueChanged<int> onSelected;

  const FloatingNavBar({
    super.key,
    required this.items,
    required this.selectedIndex,
    required this.onSelected,
  });

  static const double height = 64;
  static const double _capsule = 48;
  static const double _pad = 8;
  // Colours follow the app theme: a light bar in light mode, a dark bar in
  // dark mode; the selected capsule uses the brand gradient (same as the
  // glass add buttons) with white icon + name.
  static Color _barColor(bool isDark) =>
      isDark ? LifeFlowPalette.darkElevated : LifeFlowPalette.lightSurface;
  static Color _barBorder(bool isDark) =>
      isDark ? LifeFlowPalette.darkBorder : LifeFlowPalette.lightBorder;
  static Color _iconColor(bool isDark) => isDark
      ? LifeFlowPalette.darkTextSecondary
      : LifeFlowPalette.lightTextMuted;
  static const _selectedFg = Colors.white;

  /// Share of the bar's width the selected tab (icon + name) gets.
  static const double _selectedShare = 0.36;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final duration = LifeFlowMotion.enabled(context)
        ? const Duration(milliseconds: 420)
        : Duration.zero;

    return Center(
      heightFactor: 1,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 400),
        child: Container(
          height: height,
          decoration: BoxDecoration(
            color: _barColor(isDark),
            borderRadius: BorderRadius.circular(height / 2),
            border: Border.all(color: _barBorder(isDark)),
            boxShadow: [
              BoxShadow(
                color: isDark
                    ? Colors.black.withValues(alpha: 0.45)
                    : LifeFlowPalette.brandStart.withValues(alpha: 0.10),
                blurRadius: 24,
                offset: const Offset(0, 10),
              ),
              if (!isDark)
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.06),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
            ],
          ),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final total = constraints.maxWidth - _pad * 2;
              final wide = total * _selectedShare;
              final narrow = (total - wide) / (items.length - 1);

              return Stack(
                children: [
                  // White capsule behind the selected tab.
                  AnimatedPositioned(
                    duration: duration,
                    curve: Curves.easeOutBack,
                    left: _pad + narrow * selectedIndex + 2,
                    width: wide - 4,
                    top: (height - _capsule) / 2,
                    height: _capsule,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LifeFlowPalette.brandGradientOf(context),
                        borderRadius: const BorderRadius.all(
                          Radius.circular(_capsule / 2),
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: LifeFlowPalette.brandStartOf(
                              context,
                            ).withValues(alpha: isDark ? 0.35 : 0.28),
                            blurRadius: 12,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: _pad),
                    child: Row(
                      children: [
                        for (var i = 0; i < items.length; i++)
                          AnimatedContainer(
                            duration: duration,
                            curve: Curves.easeOutCubic,
                            width: i == selectedIndex ? wide : narrow,
                            height: height,
                            child: _NavButton(
                              item: items[i],
                              selected: i == selectedIndex,
                              duration: duration,
                              onTap: () {
                                if (i == selectedIndex) return;
                                HapticFeedback.selectionClick();
                                onSelected(i);
                              },
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _NavButton extends StatelessWidget {
  final FloatingNavItem item;
  final bool selected;
  final Duration duration;
  final VoidCallback onTap;

  const _NavButton({
    required this.item,
    required this.selected,
    required this.duration,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final fg = selected
        ? FloatingNavBar._selectedFg
        : FloatingNavBar._iconColor(isDark);

    return Semantics(
      button: true,
      selected: selected,
      label: item.label,
      excludeSemantics: true,
      child: Tooltip(
        message: item.label,
        child: InkResponse(
          onTap: onTap,
          radius: 28,
          highlightColor: Colors.transparent,
          splashColor: LifeFlowPalette.brandStartOf(
            context,
          ).withValues(alpha: 0.12),
          child: Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10),
              // Scales the icon + name down slightly if a long name or a
              // large system font would not fit.
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TweenAnimationBuilder<Color?>(
                      tween: ColorTween(end: fg),
                      duration: duration,
                      builder: (context, color, _) => Icon(
                        selected ? item.selectedIcon : item.icon,
                        color: color,
                        size: 22,
                      ),
                    ),
                    if (selected) ...[
                      const SizedBox(width: 6),
                      _FadeInLabel(
                        text: item.label,
                        color: fg,
                        duration: duration,
                      ),
                    ],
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

/// The selected tab's name, fading and sliding in as the capsule arrives.
class _FadeInLabel extends StatelessWidget {
  final String text;
  final Color color;
  final Duration duration;

  const _FadeInLabel({
    required this.text,
    required this.color,
    required this.duration,
  });

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      key: ValueKey(text),
      tween: Tween(begin: 0, end: 1),
      duration: duration,
      curve: Curves.easeOutCubic,
      builder: (context, t, child) => Opacity(
        opacity: t,
        child: Transform.translate(
          offset: Offset(8 * (1 - t), 0),
          child: child,
        ),
      ),
      child: Text(
        text,
        maxLines: 1,
        style: TextStyle(
          color: color,
          fontSize: 13,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.1,
        ),
      ),
    );
  }
}

/// Tells the screens inside the main navigation how much of the bottom the
/// floating bar covers. Screens draw their content all the way down (it
/// scrolls under the bar, nothing is cut off) but lift their add button
/// above it with [fabLocation].
class NavBarInset extends InheritedWidget {
  final double height;

  const NavBarInset({super.key, required this.height, required super.child});

  static double of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<NavBarInset>()?.height ?? 0;

  /// The usual bottom-right button spot, raised above the floating bar.
  static FloatingActionButtonLocation fabLocation(BuildContext context) {
    final inset = of(context);
    if (inset == 0) return FloatingActionButtonLocation.endFloat;
    return _RaisedEndFloat(inset);
  }

  @override
  bool updateShouldNotify(NavBarInset oldWidget) => height != oldWidget.height;
}

class _RaisedEndFloat extends StandardFabLocation
    with FabEndOffsetX, FabFloatOffsetY {
  final double inset;
  const _RaisedEndFloat(this.inset);

  @override
  double getOffsetY(
    ScaffoldPrelayoutGeometry scaffoldGeometry,
    double adjustment,
  ) => super.getOffsetY(scaffoldGeometry, adjustment) - inset;
}

/// Bottom space for a scrolling list inside the main navigation: room for
/// the floating bar plus the add button, so the last row can scroll clear
/// of both. 0 outside the main navigation (e.g. in tests).
double navListBottomSpace(BuildContext context) {
  final inset = NavBarInset.of(context);
  return inset == 0 ? 0 : inset + 72;
}
