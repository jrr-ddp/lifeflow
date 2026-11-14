import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lifeflow/app/theme/lifeflow_theme.dart';

import '../../../core/widgets/motion.dart';

/// Short "did you know" lines the dashboard help card cycles through.
/// Every tip must describe something the app really does today.
const kDashboardTips = <(IconData, String)>[
  (Icons.bolt_rounded, 'Add the Quick Add widget to your home screen'),
  (Icons.mic_none_rounded, 'Tap the mic in a text field to type by voice'),
  (Icons.touch_app_outlined, 'Double-tap the back of your phone for Quick Add'),
  (Icons.star_outline_rounded, 'Star your top categories so they come first'),
  (
    Icons.dashboard_customize_outlined,
    'Reorder cards in Settings → Dashboard cards',
  ),
  (Icons.backup_outlined, 'Make a backup before you change phones'),
];

/// Dashboard card that opens Help & Support. A light brand-tinted card
/// with a gradient icon and a tip line that changes every few seconds.
class HelpTipCard extends StatefulWidget {
  final VoidCallback onTap;
  final LifeFlowScreenColors colors;

  /// Time each tip stays on screen.
  final Duration interval;

  const HelpTipCard({
    super.key,
    required this.onTap,
    required this.colors,
    this.interval = const Duration(seconds: 8),
  });

  @override
  State<HelpTipCard> createState() => _HelpTipCardState();
}

class _HelpTipCardState extends State<HelpTipCard>
    with SingleTickerProviderStateMixin {
  int _tip = 0;
  Timer? _timer;

  // One-shot wiggle of the icon each time the tip changes.
  late final AnimationController _wiggle = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 700),
  );

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(widget.interval, (_) => _next());
  }

  void _next() {
    if (!mounted) return;
    setState(() => _tip = (_tip + 1) % kDashboardTips.length);
    if (LifeFlowMotion.enabled(context)) _wiggle.forward(from: 0);
  }

  @override
  void dispose() {
    _timer?.cancel();
    _wiggle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final start = LifeFlowPalette.brandStartOf(context);
    final end = LifeFlowPalette.brandEndOf(context);
    final motion = LifeFlowMotion.enabled(context);
    final (tipIcon, tipText) = kDashboardTips[_tip];

    return Pressable(
      child: Material(
        color: widget.colors.card,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(LifeFlowTheme.radius),
          side: BorderSide(color: end.withValues(alpha: isDark ? 0.35 : 0.22)),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () {
            HapticFeedback.lightImpact();
            widget.onTap();
          },
          child: Ink(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  end.withValues(alpha: isDark ? 0.18 : 0.10),
                  end.withValues(alpha: 0.0),
                ],
              ),
            ),
            child: Stack(
              children: [
                // Soft glow in the corner.
                Positioned(
                  right: -30,
                  top: -40,
                  child: Container(
                    width: 120,
                    height: 120,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: end.withValues(alpha: isDark ? 0.10 : 0.07),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(14, 14, 12, 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          AnimatedBuilder(
                            animation: _wiggle,
                            builder: (context, child) {
                              final t = _wiggle.value;
                              final angle =
                                  math.sin(t * math.pi * 4) * (1 - t) * 0.22;
                              return Transform.rotate(
                                angle: angle,
                                child: child,
                              );
                            },
                            child: Container(
                              width: 42,
                              height: 42,
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                  colors: [start, end],
                                ),
                                borderRadius: BorderRadius.circular(13),
                                boxShadow: [
                                  BoxShadow(
                                    color: end.withValues(alpha: 0.35),
                                    blurRadius: 12,
                                    offset: const Offset(0, 5),
                                  ),
                                ],
                              ),
                              child: const Icon(
                                Icons.auto_awesome_rounded,
                                color: Colors.white,
                                size: 22,
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Make the most of LifeFlow',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: theme.textTheme.titleSmall?.copyWith(
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  'Guides, tips & answers',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: theme.textTheme.bodySmall,
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: end.withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  'Help',
                                  style: TextStyle(
                                    color: end,
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                Icon(
                                  Icons.chevron_right_rounded,
                                  color: end,
                                  size: 18,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      // Tip strip: slides up to the next tip.
                      Container(
                        padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
                        decoration: BoxDecoration(
                          color: isDark
                              ? Colors.white.withValues(alpha: 0.05)
                              : Colors.white.withValues(alpha: 0.75),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: theme.dividerColor.withValues(alpha: 0.6),
                          ),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: ClipRect(
                                child: AnimatedSwitcher(
                                  duration: motion
                                      ? const Duration(milliseconds: 380)
                                      : Duration.zero,
                                  switchInCurve: Curves.easeOutCubic,
                                  switchOutCurve: Curves.easeInCubic,
                                  // Always two lines tall, so the card
                                  // doesn't jump between short and long tips.
                                  layoutBuilder: (current, previous) => Stack(
                                    alignment: Alignment.centerLeft,
                                    children: [
                                      Opacity(
                                        opacity: 0,
                                        child: Text(
                                          '\n',
                                          maxLines: 2,
                                          style: theme.textTheme.bodySmall
                                              ?.copyWith(height: 1.35),
                                        ),
                                      ),
                                      ...previous,
                                      ?current,
                                    ],
                                  ),
                                  transitionBuilder: (child, animation) {
                                    final incoming =
                                        child.key == ValueKey(_tip);
                                    final offset = Tween<Offset>(
                                      begin: Offset(0, incoming ? 0.8 : -0.8),
                                      end: Offset.zero,
                                    ).animate(animation);
                                    return FadeTransition(
                                      opacity: animation,
                                      child: SlideTransition(
                                        position: offset,
                                        child: child,
                                      ),
                                    );
                                  },
                                  child: Row(
                                    key: ValueKey(_tip),
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Icon(tipIcon, size: 16, color: end),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: Text(
                                          tipText,
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                          style: theme.textTheme.bodySmall
                                              ?.copyWith(
                                                height: 1.35,
                                                color: theme
                                                    .colorScheme
                                                    .onSurface
                                                    .withValues(alpha: 0.85),
                                              ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            _TipDots(
                              count: kDashboardTips.length,
                              current: _tip,
                              color: end,
                            ),
                          ],
                        ),
                      ),
                    ],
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

/// Small vertical progress dots for the tip strip.
class _TipDots extends StatelessWidget {
  final int count;
  final int current;
  final Color color;

  const _TipDots({
    required this.count,
    required this.current,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < count; i++)
          AnimatedContainer(
            duration: const Duration(milliseconds: 250),
            margin: const EdgeInsets.symmetric(vertical: 1.5),
            width: 4,
            height: i == current ? 10 : 4,
            decoration: BoxDecoration(
              color: i == current ? color : color.withValues(alpha: 0.25),
              borderRadius: BorderRadius.circular(2),
            ),
          ),
      ],
    );
  }
}
