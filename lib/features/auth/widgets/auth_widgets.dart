import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Colours of the Get Started / PIN screens for the current theme:
/// dark = white text on deep navy, light = navy text on soft lavender.
class AuthColors {
  final bool dark;

  const AuthColors._(this.dark);

  static AuthColors of(BuildContext context) =>
      AuthColors._(Theme.of(context).brightness == Brightness.dark);

  /// Main text and icon colour.
  Color get fg => dark ? Colors.white : const Color(0xFF0F172A);

  /// [fg] at [alpha] — secondary text, borders, key fills.
  Color fgA(double alpha) => fg.withValues(alpha: alpha);

  /// Muted line (subtitles, hints).
  Color get muted => dark ? fgA(0.80) : const Color(0xFF475569);

  Color get error => dark ? const Color(0xFFFFD4D4) : const Color(0xFFDC2626);

  /// Background gradient, top → bottom.
  List<Color> get background => dark
      ? const [Color(0xFF0B1230), Color(0xFF151C4F), Color(0xFF1D1250)]
      : const [Color(0xFFF8FAFF), Color(0xFFEEF1FF), Color(0xFFF4ECFF)];

  /// Strength of the coloured glows (softer on light).
  double get glow => dark ? 1 : 0.5;

  /// Cards and badges on the background.
  Color get surface => dark ? fgA(0.06) : Colors.white.withValues(alpha: 0.75);
  Color get surfaceBorder => dark ? fgA(0.12) : const Color(0xFFE2E8F0);

  /// Accent for icons on light surfaces.
  Color get accent => dark ? Colors.white : const Color(0xFF4F46E5);

  SystemUiOverlayStyle get overlay => dark
      ? SystemUiOverlayStyle.light.copyWith(
          statusBarColor: Colors.transparent,
          systemNavigationBarColor: background.last,
        )
      : SystemUiOverlayStyle.dark.copyWith(
          statusBarColor: Colors.transparent,
          systemNavigationBarColor: background.last,
        );
}

/// Theme-coloured background of every Get Started / PIN screen with soft
/// glows in the logo's colours (purple, blue, magenta, teal), so the whole
/// flow looks like one thing. Also sets the status / nav bar to match.
class AuthBackground extends StatelessWidget {
  final Widget child;

  const AuthBackground({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    final c = AuthColors.of(context);
    final g = c.glow;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: c.overlay,
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: c.background,
          ),
        ),
        child: Stack(
          children: [
            Positioned(
              right: -130,
              top: -120,
              child: _Glow(
                size: 380,
                color: const Color(0xFF7C3AED),
                alpha: 0.45 * g,
              ),
            ),
            Positioned(
              left: -150,
              top: 180,
              child: _Glow(
                size: 340,
                color: const Color(0xFF2563EB),
                alpha: 0.35 * g,
              ),
            ),
            Positioned(
              right: -120,
              bottom: 60,
              child: _Glow(
                size: 300,
                color: const Color(0xFFC026D3),
                alpha: 0.22 * g,
              ),
            ),
            Positioned(
              left: -110,
              bottom: -130,
              child: _Glow(
                size: 300,
                color: const Color(0xFF12B5A6),
                alpha: 0.22 * g,
              ),
            ),
            Positioned.fill(child: child),
          ],
        ),
      ),
    );
  }
}

/// A soft round light that fades to nothing at its edge (no blur filter, so
/// it costs nothing to draw).
class _Glow extends StatelessWidget {
  final double size;
  final Color color;
  final double alpha;

  const _Glow({required this.size, required this.color, required this.alpha});

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(
          colors: [
            color.withValues(alpha: alpha),
            color.withValues(alpha: 0),
          ],
        ),
      ),
    ),
  );
}

/// The main button of the auth flow: blue → purple gradient, white label,
/// soft purple glow. Shows a spinner while [loading]. Same in both themes.
class AuthPrimaryButton extends StatelessWidget {
  final String label;
  final IconData? icon;
  final IconData? trailingIcon;
  final VoidCallback? onPressed;
  final bool loading;

  const AuthPrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.trailingIcon,
    this.loading = false,
  });

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null && !loading;
    final radius = BorderRadius.circular(18);
    return Semantics(
      button: true,
      enabled: enabled,
      label: label,
      excludeSemantics: true,
      child: Opacity(
        opacity: onPressed == null && !loading ? 0.6 : 1,
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: radius,
            gradient: const LinearGradient(
              colors: [Color(0xFF2563EB), Color(0xFF7C3AED)],
            ),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF7C3AED).withValues(alpha: 0.35),
                blurRadius: 22,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Material(
            type: MaterialType.transparency,
            child: InkWell(
              borderRadius: radius,
              onTap: enabled
                  ? () {
                      HapticFeedback.mediumImpact();
                      onPressed!();
                    }
                  : null,
              splashColor: Colors.white.withValues(alpha: 0.18),
              child: SizedBox(
                height: 56,
                child: Center(
                  child: loading
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.4,
                            color: Colors.white,
                          ),
                        )
                      : Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (icon != null) ...[
                              Icon(icon, color: Colors.white, size: 22),
                              const SizedBox(width: 8),
                            ],
                            Flexible(
                              child: Text(
                                label,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 16.5,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 0.2,
                                ),
                              ),
                            ),
                            if (trailingIcon != null) ...[
                              const SizedBox(width: 8),
                              Icon(trailingIcon, color: Colors.white, size: 20),
                            ],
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

/// Plain text button in the theme's text colour ("Not now", "Forgot PIN?").
class AuthTextButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;

  const AuthTextButton({super.key, required this.label, this.onPressed});

  @override
  Widget build(BuildContext context) {
    return TextButton(
      onPressed: onPressed,
      style: TextButton.styleFrom(
        foregroundColor: AuthColors.of(context).fg,
        minimumSize: const Size(0, 48),
      ),
      child: Text(label, style: const TextStyle(fontWeight: FontWeight.w700)),
    );
  }
}

/// Round badge with an icon, used at the top of each auth screen.
class AuthIconBadge extends StatelessWidget {
  final IconData icon;
  final double size;

  const AuthIconBadge({super.key, required this.icon, this.size = 76});

  @override
  Widget build(BuildContext context) {
    final c = AuthColors.of(context);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: c.dark ? c.fgA(0.10) : Colors.white,
        border: Border.all(
          color: c.dark ? c.fgA(0.22) : const Color(0xFFE0E7FF),
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(
              0xFF7C3AED,
            ).withValues(alpha: c.dark ? 0.35 : 0.18),
            blurRadius: 28,
          ),
        ],
      ),
      child: Icon(icon, color: c.accent, size: size * 0.46),
    );
  }
}

/// Title + subtitle, centred.
class AuthHeading extends StatelessWidget {
  final String title;
  final String? subtitle;

  const AuthHeading({super.key, required this.title, this.subtitle});

  @override
  Widget build(BuildContext context) {
    final c = AuthColors.of(context);
    return Column(
      children: [
        Text(
          title,
          textAlign: TextAlign.center,
          style: TextStyle(
            color: c.fg,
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
            style: TextStyle(color: c.muted, fontSize: 14, height: 1.4),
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
    final c = AuthColors.of(context);
    final on = c.dark ? Colors.white : c.accent;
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
                  color: i < filled ? on : Colors.transparent,
                  border: Border.all(
                    color: i < filled ? on : c.fgA(c.dark ? 0.75 : 0.35),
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
    final fg = AuthColors.of(context).fg;
    Widget digit(String d) => PinKey(
      label: d,
      semanticLabel: d,
      onTap: enabled ? () => onDigit(d) : null,
      child: Text(
        d,
        style: TextStyle(color: fg, fontSize: 28, fontWeight: FontWeight.w600),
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
              child: Icon(Icons.backspace_outlined, color: fg, size: 24),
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
    final c = AuthColors.of(context);
    return Semantics(
      button: true,
      label: semanticLabel,
      excludeSemantics: true,
      child: Opacity(
        opacity: onTap == null ? 0.4 : 1,
        child: Material(
          color: !filled
              ? Colors.transparent
              : c.dark
              ? c.fgA(0.12)
              : Colors.white.withValues(alpha: 0.85),
          shape: CircleBorder(
            side: filled && !c.dark
                ? const BorderSide(color: Color(0xFFE2E8F0))
                : BorderSide.none,
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap == null
                ? null
                : () {
                    HapticFeedback.lightImpact();
                    onTap!();
                  },
            onLongPress: onLongPress,
            splashColor: c.fgA(0.20),
            highlightColor: c.fgA(0.08),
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

/// A short status line under the dots: error (red) or hint.
class AuthMessage extends StatelessWidget {
  final String? text;
  final bool isError;

  const AuthMessage({super.key, required this.text, this.isError = false});

  @override
  Widget build(BuildContext context) {
    final c = AuthColors.of(context);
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
                    color: isError ? c.error : c.muted,
                    fontSize: 13.5,
                    fontWeight: isError ? FontWeight.w700 : FontWeight.w500,
                  ),
                ),
        ),
      ),
    );
  }
}
