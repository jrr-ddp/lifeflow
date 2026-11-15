import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lifeflow/app/theme/lifeflow_theme.dart';

import 'life_button.dart';
import 'motion.dart';

/// Colour family of a pop-up's icon badge and main button.
enum LifeTone { brand, success, warning, danger }

Color lifeToneColor(BuildContext context, LifeTone tone) {
  final isDark = Theme.of(context).brightness == Brightness.dark;
  switch (tone) {
    case LifeTone.brand:
      return LifeFlowPalette.brandEndOf(context);
    case LifeTone.success:
      return isDark
          ? LifeFlowPalette.darkSuccess
          : LifeFlowPalette.lightSuccess;
    case LifeTone.warning:
      return isDark
          ? LifeFlowPalette.darkWarning
          : LifeFlowPalette.lightWarning;
    case LifeTone.danger:
      return isDark ? LifeFlowPalette.darkDanger : LifeFlowPalette.lightDanger;
  }
}

/// The app's pop-up: a rounded card that pops in, a glowing icon badge, a
/// bold title, the content and full-width buttons at the bottom.
class LifeDialog extends StatelessWidget {
  final IconData icon;
  final LifeTone tone;
  final String title;
  final String? message;
  final Widget? body;
  final List<Widget> actions;

  /// Spins a ring around the badge (for "working…" pop-ups).
  final bool busy;

  const LifeDialog({
    super.key,
    required this.icon,
    required this.title,
    this.tone = LifeTone.brand,
    this.message,
    this.body,
    this.actions = const [],
    this.busy = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final c = lifeToneColor(context, tone);

    return Dialog(
      backgroundColor: theme.colorScheme.surface,
      surfaceTintColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
      clipBehavior: Clip.antiAlias,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: Stack(
          children: [
            // Soft tone wash behind the badge.
            Positioned(
              left: 0,
              right: 0,
              top: 0,
              height: 120,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      c.withValues(alpha: isDark ? 0.18 : 0.10),
                      c.withValues(alpha: 0),
                    ],
                  ),
                ),
              ),
            ),
            SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(22, 24, 22, 20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: EntranceMotion(
                      style: EntranceStyle.pop,
                      child: _Badge(icon: icon, color: c, busy: busy),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    title,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  if (message != null) ...[
                    const SizedBox(height: 6),
                    Text(
                      message!,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.textTheme.bodySmall?.color,
                        height: 1.4,
                      ),
                    ),
                  ],
                  if (body != null) ...[
                    const SizedBox(height: 16),
                    EntranceMotion(
                      index: 1,
                      style: EntranceStyle.soft,
                      child: body!,
                    ),
                  ],
                  if (actions.isNotEmpty) ...[
                    const SizedBox(height: 20),
                    for (final (i, a) in actions.indexed) ...[
                      if (i > 0) const SizedBox(height: 10),
                      EntranceMotion(
                        index: 2 + i,
                        style: EntranceStyle.soft,
                        child: a,
                      ),
                    ],
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Badge extends StatefulWidget {
  final IconData icon;
  final Color color;
  final bool busy;

  const _Badge({required this.icon, required this.color, required this.busy});

  @override
  State<_Badge> createState() => _BadgeState();
}

class _BadgeState extends State<_Badge> with SingleTickerProviderStateMixin {
  /// Only "working…" pop-ups spin; others never create a controller (a
  /// lazy one first touched in dispose() would look up a dead tree).
  AnimationController? _spin;

  @override
  void initState() {
    super.initState();
    if (widget.busy) {
      _spin = AnimationController(
        vsync: this,
        duration: const Duration(milliseconds: 1100),
      )..repeat();
    }
  }

  @override
  void dispose() {
    _spin?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.color;
    final badge = Container(
      width: 64,
      height: 64,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color.lerp(c, Colors.white, 0.18)!, c],
        ),
        boxShadow: [
          BoxShadow(
            color: c.withValues(alpha: 0.35),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Icon(widget.icon, color: Colors.white, size: 30),
    );
    final spin = _spin;
    if (spin == null) return badge;
    return SizedBox(
      width: 80,
      height: 80,
      child: Stack(
        alignment: Alignment.center,
        children: [
          AnimatedBuilder(
            animation: spin,
            builder: (_, _) => CustomPaint(
              size: const Size(80, 80),
              painter: _ArcPainter(spin.value, c),
            ),
          ),
          badge,
        ],
      ),
    );
  }
}

class _ArcPainter extends CustomPainter {
  final double t;
  final Color color;

  _ArcPainter(this.t, this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final rect = (Offset.zero & size).deflate(2);
    final track = Paint()
      ..color = color.withValues(alpha: 0.12)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.5;
    canvas.drawArc(rect, 0, math.pi * 2, false, track);
    final arc = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 3.5;
    canvas.drawArc(rect, t * math.pi * 2, math.pi * 0.6, false, arc);
  }

  @override
  bool shouldRepaint(_ArcPainter old) => old.t != t || old.color != color;
}

/// Bulleted list with coloured dots (inside a pop-up).
class LifeBulletList extends StatelessWidget {
  final List<String> items;
  final Color color;
  final IconData icon;

  const LifeBulletList({
    super.key,
    required this.items,
    required this.color,
    this.icon = Icons.circle,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: isDark ? 0.10 : 0.06),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withValues(alpha: 0.18)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final item in items)
            Padding(
              padding: const EdgeInsets.only(bottom: 7),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: 3),
                    child: Icon(
                      icon,
                      size: icon == Icons.circle ? 7 : 15,
                      color: color,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      item,
                      style: theme.textTheme.bodyMedium?.copyWith(height: 1.3),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// A tip box with an icon (e.g. "Use Create Backup for a full copy").
class LifeTipBox extends StatelessWidget {
  final IconData icon;
  final String text;
  final Color? color;

  const LifeTipBox({
    super.key,
    required this.icon,
    required this.text,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final c = color ?? LifeFlowPalette.brandEndOf(context);
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: c.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: c),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              style: theme.textTheme.bodySmall?.copyWith(
                fontWeight: FontWeight.w600,
                height: 1.35,
                color: theme.textTheme.bodyMedium?.color,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Plain outlined secondary button for pop-ups (Cancel, Not now).
class LifeSecondaryButton extends StatelessWidget {
  final String label;
  final VoidCallback onPressed;
  final IconData? icon;
  final Color? color;

  const LifeSecondaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    final c = color ?? Theme.of(context).textTheme.bodyMedium?.color;
    return SizedBox(
      height: 50,
      child: OutlinedButton.icon(
        onPressed: () {
          HapticFeedback.selectionClick();
          onPressed();
        },
        icon: icon == null ? const SizedBox.shrink() : Icon(icon, size: 18),
        label: Text(label),
        style: OutlinedButton.styleFrom(
          foregroundColor: c,
          side: BorderSide(
            color: (color ?? Theme.of(context).dividerColor).withValues(
              alpha: color == null ? 1 : 0.5,
            ),
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(LifeFlowTheme.buttonRadius),
          ),
        ),
      ),
    );
  }
}

/// Asks to confirm something. Returns true when the main button is tapped.
Future<bool> showLifeConfirm(
  BuildContext context, {
  required IconData icon,
  required String title,
  required String confirmLabel,
  String? message,
  List<String>? bullets,
  String? note,
  IconData? confirmIcon,
  String cancelLabel = 'Cancel',
  LifeTone tone = LifeTone.brand,
  bool destructive = false,
}) async {
  final c = lifeToneColor(context, destructive ? LifeTone.danger : tone);
  final ok = await showDialog<bool>(
    context: context,
    builder: (ctx) => LifeDialog(
      icon: icon,
      tone: destructive ? LifeTone.danger : tone,
      title: title,
      message: message,
      body: bullets == null && note == null
          ? null
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (bullets != null) LifeBulletList(items: bullets, color: c),
                if (bullets != null && note != null) const SizedBox(height: 10),
                if (note != null)
                  LifeTipBox(
                    icon: destructive
                        ? Icons.warning_amber_rounded
                        : Icons.lightbulb_outline_rounded,
                    text: note,
                    color: destructive ? c : null,
                  ),
              ],
            ),
      actions: [
        LifeButton(
          label: confirmLabel,
          icon: confirmIcon,
          kind: destructive ? LifeButtonKind.danger : LifeButtonKind.primary,
          onPressed: () => Navigator.pop(ctx, true),
        ),
        LifeSecondaryButton(
          label: cancelLabel,
          onPressed: () => Navigator.pop(ctx, false),
        ),
      ],
    ),
  );
  return ok ?? false;
}

/// Shows a result or an explanation with one button.
Future<void> showLifeNotice(
  BuildContext context, {
  required IconData icon,
  required String title,
  String? message,
  List<String>? bullets,
  String? note,
  LifeTone tone = LifeTone.success,
  String buttonLabel = 'Got it',
}) {
  final c = lifeToneColor(context, tone);
  return showDialog<void>(
    context: context,
    builder: (ctx) => LifeDialog(
      icon: icon,
      tone: tone,
      title: title,
      message: message,
      body: bullets == null && note == null
          ? null
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (bullets != null)
                  LifeBulletList(
                    items: bullets,
                    color: c,
                    icon: Icons.check_rounded,
                  ),
                if (bullets != null && note != null) const SizedBox(height: 10),
                if (note != null)
                  LifeTipBox(icon: Icons.lightbulb_outline_rounded, text: note),
              ],
            ),
      actions: [
        LifeButton(label: buttonLabel, onPressed: () => Navigator.pop(ctx)),
      ],
    ),
  );
}

/// Shows a "working…" pop-up that can't be dismissed; close it with
/// `Navigator.pop(context)`. [status] updates the line under the title.
void showLifeProgress(
  BuildContext context, {
  required IconData icon,
  required String title,
  ValueListenable<String>? status,
  LifeTone tone = LifeTone.brand,
}) {
  showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (_) => PopScope(
      canPop: false,
      child: LifeDialog(
        icon: icon,
        tone: tone,
        title: title,
        busy: true,
        body: status == null
            ? null
            : ValueListenableBuilder<String>(
                valueListenable: status,
                builder: (context, s, _) => AnimatedSwitcher(
                  duration: const Duration(milliseconds: 200),
                  child: Text(
                    s,
                    key: ValueKey(s),
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ),
              ),
      ),
    ),
  );
}

/// One choice in [showLifeChoiceSheet].
class LifeChoice<T> {
  final T value;
  final String title;
  final String? subtitle;
  final IconData? icon;
  final Color? color;

  const LifeChoice({
    required this.value,
    required this.title,
    this.subtitle,
    this.icon,
    this.color,
  });
}

/// A bottom pop-up listing choices; the current one is ticked. Returns the
/// picked value, or null when dismissed. Use [none] to allow "no choice".
Future<(T?,)?> showLifeChoiceSheet<T>(
  BuildContext context, {
  required String title,
  required List<LifeChoice<T>> choices,
  required T? selected,
  String? subtitle,
  String? footer,
}) {
  final theme = Theme.of(context);
  return showModalBottomSheet<(T?,)>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    backgroundColor: theme.colorScheme.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (ctx) => ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(ctx).height * 0.85,
      ),
      child: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                title,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
              if (subtitle != null) ...[
                const SizedBox(height: 2),
                Text(subtitle, style: theme.textTheme.bodySmall),
              ],
              const SizedBox(height: 14),
              for (final (i, ch) in choices.indexed)
                EntranceMotion(
                  index: i.clamp(0, 6),
                  style: EntranceStyle.soft,
                  child: _ChoiceTile<T>(
                    choice: ch,
                    selected: ch.value == selected,
                    onTap: () {
                      HapticFeedback.selectionClick();
                      Navigator.pop(ctx, (ch.value,));
                    },
                  ),
                ),
              if (footer != null) ...[
                const SizedBox(height: 6),
                LifeTipBox(icon: Icons.info_outline_rounded, text: footer),
              ],
            ],
          ),
        ),
      ),
    ),
  );
}

class _ChoiceTile<T> extends StatelessWidget {
  final LifeChoice<T> choice;
  final bool selected;
  final VoidCallback onTap;

  const _ChoiceTile({
    required this.choice,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final brand = LifeFlowPalette.brandEndOf(context);
    final c = choice.color ?? brand;

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Pressable(
        child: Material(
          color: selected
              ? brand.withValues(alpha: isDark ? 0.16 : 0.08)
              : theme.colorScheme.onSurface.withValues(alpha: 0.03),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: BorderSide(
              color: selected
                  ? brand.withValues(alpha: 0.55)
                  : theme.dividerColor,
              width: selected ? 1.5 : 1,
            ),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 11, 12, 11),
              child: Row(
                children: [
                  if (choice.icon != null) ...[
                    Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        color: c.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(11),
                      ),
                      child: Icon(choice.icon, size: 19, color: c),
                    ),
                    const SizedBox(width: 12),
                  ],
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          choice.title,
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                            color: selected ? brand : null,
                          ),
                        ),
                        if (choice.subtitle != null)
                          Text(
                            choice.subtitle!,
                            style: theme.textTheme.bodySmall,
                          ),
                      ],
                    ),
                  ),
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 200),
                    transitionBuilder: (child, a) =>
                        ScaleTransition(scale: a, child: child),
                    child: selected
                        ? Icon(
                            Icons.check_circle_rounded,
                            key: const ValueKey('on'),
                            color: brand,
                            size: 22,
                          )
                        : Icon(
                            Icons.radio_button_unchecked_rounded,
                            key: const ValueKey('off'),
                            color: theme.dividerColor,
                            size: 22,
                          ),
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
