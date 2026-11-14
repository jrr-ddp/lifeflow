import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lifeflow/app/theme/lifeflow_theme.dart';
import 'package:lifeflow/app/theme/theme_provider.dart';

import 'card_kit.dart';
import 'motion.dart';

/// Height of a module's top bar (title with icon + subtitle).
const double kModuleToolbarHeight = 64;

/// Title for the top bar of each main tab: the module's gradient icon,
/// its name and a short line under it. Slides in once when the tab opens.
class ModuleTitle extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String title;
  final String subtitle;

  const ModuleTitle({
    super.key,
    required this.icon,
    required this.color,
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return EntranceMotion(
      style: EntranceStyle.fromLeft,
      child: MediaQuery.withClampedTextScaling(
        maxScaleFactor: 1.25,
        child: Row(
          children: [
            CardIconTile(icon: icon, color: color, size: 38),
            const SizedBox(width: 12),
            Flexible(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w800,
                      fontSize: 20,
                      letterSpacing: -0.3,
                      height: 1.15,
                    ),
                  ),
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall?.copyWith(
                      fontSize: 12,
                      height: 1.25,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Round-square action button for a module's top bar. [active] tints it
/// (e.g. a filter is on); [showDot] adds a small red dot.
class HeaderAction extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;
  final Color? color;
  final bool active;
  final bool showDot;

  /// Optional custom icon widget (for animated icons).
  final Widget? child;

  const HeaderAction({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    this.color,
    this.active = false,
    this.showDot = false,
    this.child,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final tint = color ?? LifeFlowPalette.brandEndOf(context);
    final fg = active || color != null
        ? tint
        : theme.colorScheme.onSurface.withValues(alpha: 0.8);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 3),
      child: Tooltip(
        message: tooltip,
        child: Pressable(
          pressedScale: 0.9,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Material(
                color: active
                    ? tint.withValues(alpha: isDark ? 0.24 : 0.16)
                    : tint.withValues(alpha: isDark ? 0.12 : 0.07),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                  side: BorderSide(
                    color: tint.withValues(
                      alpha: active ? 0.45 : (isDark ? 0.22 : 0.14),
                    ),
                  ),
                ),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: onPressed == null
                      ? null
                      : () {
                          HapticFeedback.lightImpact();
                          onPressed!();
                        },
                  child: SizedBox(
                    width: 40,
                    height: 40,
                    child: Center(
                      child: IconTheme(
                        data: IconThemeData(color: fg, size: 21),
                        child: child ?? Icon(icon),
                      ),
                    ),
                  ),
                ),
              ),
              if (showDot)
                Positioned(
                  top: -2,
                  right: -2,
                  child: Container(
                    width: 10,
                    height: 10,
                    decoration: BoxDecoration(
                      color: theme.colorScheme.error,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: theme.colorScheme.surface,
                        width: 2,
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

/// Light / dark switch: the sun and moon spin and swap.
class ThemeToggleAction extends ConsumerWidget {
  const ThemeToggleAction({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return HeaderAction(
      icon: isDark ? Icons.light_mode_rounded : Icons.dark_mode_rounded,
      tooltip: isDark ? 'Light theme' : 'Dark theme',
      onPressed: () => ref.read(themeProvider.notifier).toggleTheme(),
      child: AnimatedSwitcher(
        duration: LifeFlowMotion.enabled(context)
            ? const Duration(milliseconds: 450)
            : Duration.zero,
        switchInCurve: Curves.easeOutBack,
        transitionBuilder: (child, a) => RotationTransition(
          turns: Tween<double>(begin: 0.5, end: 1).animate(a),
          child: ScaleTransition(scale: a, child: child),
        ),
        child: Icon(
          isDark ? Icons.light_mode_rounded : Icons.dark_mode_rounded,
          key: ValueKey(isDark),
          color: isDark ? const Color(0xFFFBBF24) : const Color(0xFF6366F1),
        ),
      ),
    );
  }
}

/// Settings gear that turns a quarter as it opens Settings.
class SettingsAction extends StatefulWidget {
  final VoidCallback onPressed;

  const SettingsAction({super.key, required this.onPressed});

  @override
  State<SettingsAction> createState() => _SettingsActionState();
}

class _SettingsActionState extends State<SettingsAction> {
  double _turns = 0;

  @override
  Widget build(BuildContext context) {
    return HeaderAction(
      icon: Icons.settings_rounded,
      tooltip: 'Settings',
      onPressed: () {
        setState(() => _turns += 0.25);
        widget.onPressed();
      },
      child: AnimatedRotation(
        turns: _turns,
        duration: LifeFlowMotion.enabled(context)
            ? const Duration(milliseconds: 400)
            : Duration.zero,
        curve: Curves.easeOutBack,
        child: const Icon(Icons.settings_rounded),
      ),
    );
  }
}

/// "Good morning" / "Good afternoon" / "Good evening".
String greetingFor(DateTime now) {
  final h = now.hour;
  if (h < 12) return 'Good morning';
  if (h < 17) return 'Good afternoon';
  return 'Good evening';
}
