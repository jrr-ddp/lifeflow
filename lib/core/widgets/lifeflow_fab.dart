import 'dart:ui';

import 'package:flutter/material.dart';

import '../../app/theme/lifeflow_theme.dart';

/// The app's floating action button: frosted glass tinted with the brand
/// blue-to-purple gradient — the same look as the dashboard's "Quick Add"
/// button, so every screen's add button reads as one visual language.
///
/// With a [label] it is a pill (icon + text); without one it is a round
/// icon button. [small] gives the compact secondary size (e.g. Templates).
class LifeFlowFab extends StatelessWidget {
  final IconData icon;
  final String? label;
  final VoidCallback? onPressed;
  final String? tooltip;
  final bool small;

  const LifeFlowFab({
    super.key,
    required this.icon,
    this.label,
    required this.onPressed,
    this.tooltip,
    this.small = false,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final gradientStart = LifeFlowPalette.brandStartOf(context);
    final gradientEnd = LifeFlowPalette.brandEndOf(context);
    final enabled = onPressed != null;
    final radius = small ? 20.0 : 28.0;
    final size = small ? 44.0 : 56.0;
    // Solid brand gradient (reads as one clean colour on light and dark).
    final alpha = enabled ? 1.0 : 0.35;

    final Widget content = label == null
        ? SizedBox(
            width: size,
            height: size,
            child: Icon(icon, color: Colors.white, size: small ? 22 : 24),
          )
        : Padding(
            padding: EdgeInsets.symmetric(
              horizontal: small ? 16 : 22,
              vertical: small ? 11 : 16,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, color: Colors.white, size: small ? 20 : 24),
                const SizedBox(width: 10),
                Text(
                  label!,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
              ],
            ),
          );

    Widget button = Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        boxShadow: [
          if (enabled)
            BoxShadow(
              color: gradientStart.withValues(alpha: isDark ? 0.45 : 0.30),
              blurRadius: small ? 16 : 26,
              offset: Offset(0, small ? 6 : 12),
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
                  gradientStart.withValues(alpha: alpha),
                  gradientEnd.withValues(alpha: alpha),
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
                onTap: onPressed,
                borderRadius: BorderRadius.circular(radius),
                splashColor: Colors.white.withValues(alpha: 0.15),
                highlightColor: Colors.white.withValues(alpha: 0.08),
                child: content,
              ),
            ),
          ),
        ),
      ),
    );

    button = Semantics(
      button: true,
      enabled: enabled,
      label: label ?? tooltip,
      child: button,
    );
    final tip = tooltip;
    if (tip != null && label == null) {
      button = Tooltip(message: tip, child: button);
    }
    return button;
  }
}
