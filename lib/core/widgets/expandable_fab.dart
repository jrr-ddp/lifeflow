import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Floating "Quick Add" button. Tapping it opens a compact grid of actions
/// in a bottom sheet, rather than stacking them as a tall vertical list of
/// pills above the button — six actions in a speed-dial spans almost the
/// full screen height and reads as cluttered no matter how the pills are
/// styled; a grid keeps them within reach of the thumb in two short rows.
class ExpandableFAB extends StatefulWidget {
  final List<FABMenuItem> items;

  const ExpandableFAB({super.key, required this.items});

  @override
  State<ExpandableFAB> createState() => _ExpandableFABState();
}

class _ExpandableFABState extends State<ExpandableFAB> {
  bool _isOpen = false;

  Future<void> _openSheet() async {
    HapticFeedback.mediumImpact();
    setState(() => _isOpen = true);

    // showModalBottomSheet supplies its own full-screen barrier — no need
    // for a hand-rolled scrim (that's what produced the earlier bug where
    // the pop-out menu overlapped the dashboard with no dimming at all).
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (sheetContext) => _QuickAddSheet(items: widget.items),
    );

    if (mounted) setState(() => _isOpen = false);
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return _GlassFabButton(
      isExpanded: _isOpen,
      isDark: isDark,
      onTap: _openSheet,
    );
  }
}

/// The grid of quick actions, presented as a floating glass card anchored
/// to the bottom of the screen.
class _QuickAddSheet extends StatelessWidget {
  final List<FABMenuItem> items;

  const _QuickAddSheet({required this.items});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return SafeArea(
      top: false,
      child: Container(
        margin: const EdgeInsets.fromLTRB(12, 0, 12, 12),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(28),
          boxShadow: [
            // A brand-colored ambient shadow (same trick used on the
            // dashboard's own glass cards) so the sheet visibly lifts off
            // a light-theme dashboard — a plain black shadow alone reads
            // as flat when both the sheet and the page behind it are pale.
            BoxShadow(
              color: const Color(0xFF2E9DF7).withValues(
                alpha: isDark ? 0.20 : 0.16,
              ),
              blurRadius: 40,
              offset: const Offset(0, -6),
            ),
            BoxShadow(
              color: Colors.black.withValues(alpha: isDark ? 0.45 : 0.16),
              blurRadius: 24,
              offset: const Offset(0, -2),
            ),
          ],
        ),
        // Real backdrop blur (matching the FAB button itself) instead of a
        // near-opaque tinted surface — the dashboard behind it now actually
        // shows through, softened, rather than the sheet reading as a
        // plain solid card.
        child: ClipRRect(
          borderRadius: BorderRadius.circular(28),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
            child: Container(
              padding: const EdgeInsets.fromLTRB(18, 14, 18, 18),
              decoration: BoxDecoration(
                // A flat single-color tint over a translucent surface read
                // as plain grey on a light background — a faint blue-to-
                // purple gradient (the same brand pair as the FAB button
                // and icon badges) instead gives it an actual glass tint.
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    Color.alphaBlend(
                      const Color(0xFF2E9DF7).withValues(
                        alpha: isDark ? 0.22 : 0.20,
                      ),
                      theme.colorScheme.surface.withValues(
                        alpha: isDark ? 0.55 : 0.72,
                      ),
                    ),
                    Color.alphaBlend(
                      const Color(0xFF8E2DE2).withValues(
                        alpha: isDark ? 0.20 : 0.16,
                      ),
                      theme.colorScheme.surface.withValues(
                        alpha: isDark ? 0.55 : 0.72,
                      ),
                    ),
                  ],
                ),
                border: Border.all(
                  color: isDark
                      ? Colors.white.withValues(alpha: 0.18)
                      : const Color(0xFF2E9DF7).withValues(alpha: 0.32),
                  width: 1.4,
                ),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 40,
                    height: 4,
                    margin: const EdgeInsets.only(bottom: 14),
                    decoration: BoxDecoration(
                      color: theme.dividerColor,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  Row(
                    children: [
                      Text(
                        'Quick Add',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const Spacer(),
                      IconButton(
                        visualDensity: VisualDensity.compact,
                        icon: const Icon(Icons.close),
                        onPressed: () => Navigator.pop(context),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  GridView.count(
                    crossAxisCount: 3,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    mainAxisSpacing: 12,
                    crossAxisSpacing: 12,
                    childAspectRatio: 0.82,
                    children: [
                      for (final item in items) _QuickAddTile(item: item),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _QuickAddTile extends StatelessWidget {
  final FABMenuItem item;

  const _QuickAddTile({required this.item});

  Future<void> _handleTap(BuildContext context) async {
    HapticFeedback.mediumImpact();
    Navigator.pop(context);
    // Let the sheet's dismiss animation finish before pushing the next
    // route, so the two transitions don't visually collide.
    await Future.delayed(const Duration(milliseconds: 180));
    await item.onTap();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: () => _handleTap(context),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 6),
          decoration: BoxDecoration(
            color: item.color.withValues(alpha: isDark ? 0.14 : 0.09),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: item.color.withValues(alpha: isDark ? 0.28 : 0.16),
            ),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      Color.lerp(item.color, Colors.white, 0.16)!,
                      Color.lerp(item.color, Colors.black, 0.22)!,
                    ],
                  ),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: isDark ? 0.20 : 0.55),
                    width: 1.2,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: item.color.withValues(
                        alpha: isDark ? 0.35 : 0.26,
                      ),
                      blurRadius: 14,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: Icon(item.icon, color: Colors.white, size: 22),
              ),
              const SizedBox(height: 8),
              // Flexible + FittedBox instead of a plain Text: when the
              // label needs 2 lines (long text, or a larger system font
              // size), a plain Text can grow taller than the grid cell
              // and paint past the tile's own bounds. Content painted
              // outside a RenderBox's bounds is still visible but is
              // outside its hit-test area, so the label looked tappable
              // but silently ate no taps — only the icon above it did.
              // Scaling the text down to fit keeps it fully inside the
              // InkWell's tappable region.
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    item.label,
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    // Explicit onSurface color at full opacity — the
                    // theme's default labelSmall color is a muted grey
                    // meant for captions, which read as washed-out/low
                    // contrast against the light glass tile background.
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      fontWeight: FontWeight.w600,
                      height: 1.15,
                      color: Theme.of(context).colorScheme.onSurface,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The main toggle button, styled as frosted glass — a real backdrop blur
/// over whatever dashboard content sits behind it, tinted with the same
/// blue-to-purple gradient as the app's brand mark (the home-screen Quick
/// Add widget's badge), so the two feel like one visual language.
class _GlassFabButton extends StatelessWidget {
  final bool isExpanded;
  final bool isDark;
  final VoidCallback onTap;

  const _GlassFabButton({
    required this.isExpanded,
    required this.isDark,
    required this.onTap,
  });

  static const _gradientStart = Color(0xFF2E9DF7);
  static const _gradientEnd = Color(0xFF8E2DE2);

  @override
  Widget build(BuildContext context) {
    const radius = 28.0;

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        boxShadow: [
          BoxShadow(
            color: _gradientEnd.withValues(alpha: isDark ? 0.35 : 0.28),
            blurRadius: 26,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(radius),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(radius),
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  _gradientStart.withValues(alpha: isDark ? 0.55 : 0.68),
                  _gradientEnd.withValues(alpha: isDark ? 0.55 : 0.68),
                ],
              ),
              border: Border.all(
                color: Colors.white.withValues(alpha: isDark ? 0.22 : 0.45),
                width: 1.2,
              ),
            ),
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: onTap,
                borderRadius: BorderRadius.circular(radius),
                splashColor: Colors.white.withValues(alpha: 0.15),
                highlightColor: Colors.white.withValues(alpha: 0.08),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 22,
                    vertical: 16,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      AnimatedSwitcher(
                        duration: const Duration(milliseconds: 200),
                        child: Icon(
                          isExpanded ? Icons.close : Icons.add,
                          key: ValueKey(isExpanded),
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(width: 10),
                      AnimatedSwitcher(
                        duration: const Duration(milliseconds: 200),
                        child: Text(
                          isExpanded ? 'Close' : 'Quick Add',
                          key: ValueKey(isExpanded),
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// FAB Menu Item
class FABMenuItem {
  final String label;
  final String? subtitle;
  final IconData icon;
  final Color color;
  final Future<void> Function() onTap;

  const FABMenuItem({
    required this.label,
    this.subtitle,
    required this.icon,
    required this.color,
    required this.onTap,
  });
}
