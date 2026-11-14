import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lifeflow/app/theme/lifeflow_theme.dart';

/// Full-screen brand gradient with soft light circles — the background of
/// every sign-in / PIN screen, so the whole flow looks like one thing.
class AuthBackground extends StatelessWidget {
  final Widget child;

  const AuthBackground({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            LifeFlowPalette.brandStartOf(context),
            LifeFlowPalette.brandEndOf(context),
          ],
        ),
      ),
      child: Stack(
        children: [
          const Positioned(
            right: -90,
            top: -80,
            child: _Glow(size: 280, alpha: 0.10),
          ),
          const Positioned(
            left: -110,
            top: 220,
            child: _Glow(size: 240, alpha: 0.06),
          ),
          const Positioned(
            right: -60,
            bottom: -100,
            child: _Glow(size: 260, alpha: 0.07),
          ),
          Positioned.fill(child: child),
        ],
      ),
    );
  }
}

class _Glow extends StatelessWidget {
  final double size;
  final double alpha;

  const _Glow({required this.size, required this.alpha});

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      color: Colors.white.withValues(alpha: alpha),
    ),
  );
}

/// Round frosted badge with an icon, used at the top of each auth screen.
class AuthIconBadge extends StatelessWidget {
  final IconData icon;
  final double size;

  const AuthIconBadge({super.key, required this.icon, this.size = 76});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: Colors.white.withValues(alpha: 0.16),
        border: Border.all(color: Colors.white.withValues(alpha: 0.30)),
      ),
      child: Icon(icon, color: Colors.white, size: size * 0.46),
    );
  }
}

/// Title + subtitle in white, centred.
class AuthHeading extends StatelessWidget {
  final String title;
  final String? subtitle;

  const AuthHeading({super.key, required this.title, this.subtitle});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          title,
          textAlign: TextAlign.center,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 24,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.3,
          ),
        ),
        if (subtitle != null) ...[
          const SizedBox(height: 6),
          Text(
            subtitle!,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.80),
              fontSize: 14,
              height: 1.4,
            ),
          ),
        ],
      ],
    );
  }
}

/// PIN progress dots. Shows [slots] dots with the first [filled] solid; a
/// change of [shakeKey] shakes them (wrong PIN / mismatch).
class PinDots extends StatelessWidget {
  final int filled;
  final int slots;
  final int shakeKey;

  const PinDots({
    super.key,
    required this.filled,
    required this.slots,
    this.shakeKey = 0,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: '$filled of $slots digits entered',
      excludeSemantics: true,
      child: TweenAnimationBuilder<double>(
        key: ValueKey(shakeKey),
        tween: Tween(begin: shakeKey == 0 ? 1 : 0, end: 1),
        duration: const Duration(milliseconds: 420),
        builder: (context, t, child) => Transform.translate(
          offset: Offset(math.sin(t * math.pi * 6) * (1 - t) * 14, 0),
          child: child,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var i = 0; i < slots; i++)
              AnimatedContainer(
                duration: const Duration(milliseconds: 160),
                curve: Curves.easeOutBack,
                margin: const EdgeInsets.symmetric(horizontal: 8),
                width: i < filled ? 16 : 14,
                height: i < filled ? 16 : 14,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: i < filled ? Colors.white : Colors.transparent,
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.75),
                    width: 2,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Banking-style number pad: 1–9, an optional left key (fingerprint or
/// confirm), 0 and delete. Scales down to fit short screens.
class PinPad extends StatelessWidget {
  final ValueChanged<String> onDigit;
  final VoidCallback onDelete;
  final bool enabled;

  /// Bottom-left key (e.g. fingerprint, or ✓ to continue); empty if null.
  final Widget? leftKey;

  const PinPad({
    super.key,
    required this.onDigit,
    required this.onDelete,
    this.enabled = true,
    this.leftKey,
  });

  @override
  Widget build(BuildContext context) {
    Widget digit(String d) => PinKey(
      label: d,
      semanticLabel: d,
      onTap: enabled ? () => onDigit(d) : null,
      child: Text(
        d,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 28,
          fontWeight: FontWeight.w600,
        ),
      ),
    );

    Widget row(List<Widget> keys) => Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final k in keys)
          Padding(padding: const EdgeInsets.all(9), child: k),
      ],
    );

    return FittedBox(
      fit: BoxFit.scaleDown,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          row([digit('1'), digit('2'), digit('3')]),
          row([digit('4'), digit('5'), digit('6')]),
          row([digit('7'), digit('8'), digit('9')]),
          row([
            leftKey ?? const SizedBox(width: PinKey.size, height: PinKey.size),
            digit('0'),
            PinKey(
              semanticLabel: 'Delete',
              filled: false,
              onTap: enabled ? onDelete : null,
              onLongPress: enabled ? onDelete : null,
              child: const Icon(
                Icons.backspace_outlined,
                color: Colors.white,
                size: 24,
              ),
            ),
          ]),
        ],
      ),
    );
  }
}

/// One round key of the [PinPad].
class PinKey extends StatelessWidget {
  static const double size = 72;

  final Widget child;
  final String? label;
  final String semanticLabel;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final bool filled;

  const PinKey({
    super.key,
    required this.child,
    required this.semanticLabel,
    this.label,
    this.onTap,
    this.onLongPress,
    this.filled = true,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: semanticLabel,
      excludeSemantics: true,
      child: Opacity(
        opacity: onTap == null ? 0.4 : 1,
        child: Material(
          color: filled
              ? Colors.white.withValues(alpha: 0.12)
              : Colors.transparent,
          shape: const CircleBorder(),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap == null
                ? null
                : () {
                    HapticFeedback.lightImpact();
                    onTap!();
                  },
            onLongPress: onLongPress,
            splashColor: Colors.white.withValues(alpha: 0.25),
            highlightColor: Colors.white.withValues(alpha: 0.10),
            child: SizedBox(
              width: size,
              height: size,
              child: Center(child: child),
            ),
          ),
        ),
      ),
    );
  }
}

/// A short status line under the dots: error (light red) or hint (white).
class AuthMessage extends StatelessWidget {
  final String? text;
  final bool isError;

  const AuthMessage({super.key, required this.text, this.isError = false});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 40,
      child: Center(
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 200),
          child: text == null
              ? const SizedBox.shrink()
              : Text(
                  text!,
                  key: ValueKey(text),
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  style: TextStyle(
                    color: isError
                        ? const Color(0xFFFFD4D4)
                        : Colors.white.withValues(alpha: 0.85),
                    fontSize: 13.5,
                    fontWeight: isError ? FontWeight.w700 : FontWeight.w500,
                  ),
                ),
        ),
      ),
    );
  }
}
