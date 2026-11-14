import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lifeflow/app/theme/lifeflow_theme.dart';

import 'motion.dart';

enum LifeButtonKind {
  /// Brand gradient — the main action on a screen (Save, Add, Continue).
  primary,

  /// Red gradient — destructive actions (Delete, Erase).
  danger,

  /// Soft brand tint — secondary actions next to a primary one.
  tonal,
}

/// The app's main button: brand gradient, white bold label, soft coloured
/// shadow, and a small press-down. Shows a spinner while [loading].
class LifeButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool loading;
  final LifeButtonKind kind;
  final double height;

  const LifeButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.loading = false,
    this.kind = LifeButtonKind.primary,
    this.height = 52,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final enabled = onPressed != null && !loading;

    final List<Color> colors = switch (kind) {
      LifeButtonKind.primary => [
        LifeFlowPalette.brandStartOf(context),
        // A touch deeper than the brand end so white text stays readable.
        Color.lerp(LifeFlowPalette.brandEndOf(context), Colors.black, 0.12)!,
      ],
      LifeButtonKind.danger => const [Color(0xFFDC2626), Color(0xFFB91C1C)],
      LifeButtonKind.tonal => [
        LifeFlowPalette.brandEndOf(
          context,
        ).withValues(alpha: isDark ? 0.20 : 0.12),
        LifeFlowPalette.brandEndOf(
          context,
        ).withValues(alpha: isDark ? 0.20 : 0.12),
      ],
    };
    final fg = kind == LifeButtonKind.tonal
        ? LifeFlowPalette.brandEndOf(context)
        : Colors.white;
    final shadow = kind == LifeButtonKind.tonal ? null : colors.last;

    return Semantics(
      button: true,
      enabled: enabled,
      label: label,
      excludeSemantics: true,
      child: Pressable(
        child: AnimatedOpacity(
          duration: const Duration(milliseconds: 200),
          opacity: enabled || loading ? 1 : 0.45,
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: colors,
              ),
              borderRadius: BorderRadius.circular(LifeFlowTheme.buttonRadius),
              boxShadow: shadow == null || !enabled
                  ? null
                  : [
                      BoxShadow(
                        color: shadow.withValues(alpha: isDark ? 0.45 : 0.32),
                        blurRadius: 16,
                        offset: const Offset(0, 6),
                      ),
                    ],
            ),
            child: Material(
              color: Colors.transparent,
              borderRadius: BorderRadius.circular(LifeFlowTheme.buttonRadius),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                splashColor: Colors.white.withValues(alpha: 0.18),
                highlightColor: Colors.white.withValues(alpha: 0.08),
                onTap: enabled
                    ? () {
                        HapticFeedback.mediumImpact();
                        onPressed!();
                      }
                    : null,
                child: SizedBox(
                  height: height,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 18),
                    child: Center(
                      child: AnimatedSwitcher(
                        duration: const Duration(milliseconds: 200),
                        child: loading
                            ? SizedBox(
                                key: const ValueKey('loading'),
                                width: 22,
                                height: 22,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2.4,
                                  color: fg,
                                ),
                              )
                            : FittedBox(
                                key: const ValueKey('label'),
                                fit: BoxFit.scaleDown,
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    if (icon != null) ...[
                                      Icon(icon, color: fg, size: 21),
                                      const SizedBox(width: 8),
                                    ],
                                    Text(
                                      label,
                                      maxLines: 1,
                                      style: TextStyle(
                                        color: fg,
                                        fontSize: 16,
                                        fontWeight: FontWeight.w800,
                                        letterSpacing: 0.2,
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
            ),
          ),
        ),
      ),
    );
  }
}
