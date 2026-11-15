import 'dart:math' as math;

import '../../core/branding/app_brand.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lifeflow/app/theme/lifeflow_theme.dart';
import 'package:lifeflow/app/theme/theme_provider.dart';

/// Splash shown while the app starts. The background follows the theme
/// (light / dark); the logo drops in with a bounce and a soft glow, the
/// name types in letter by letter, then the byline and tagline rise in.
/// While loading continues, the logo floats gently, rings ripple out and
/// three dots pulse. Everything shows at once with "Remove animations" on.
class ThemedSplashScreen extends ConsumerStatefulWidget {
  const ThemedSplashScreen({super.key});

  @override
  ConsumerState<ThemedSplashScreen> createState() => _ThemedSplashScreenState();
}

class _ThemedSplashScreenState extends ConsumerState<ThemedSplashScreen>
    with TickerProviderStateMixin {
  /// One-time entrance (logo, name, texts).
  late final AnimationController _intro = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1500),
  );

  /// Gentle repeating motion while the app keeps loading.
  late final AnimationController _loop = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2400),
  );

  @override
  void initState() {
    super.initState();
    _intro.forward();
    _loop.repeat();
  }

  @override
  void dispose() {
    _intro.dispose();
    _loop.dispose();
    super.dispose();
  }

  /// 0→1 progress of [t] inside the [start, end] slice of the intro.
  static double _slice(double t, double start, double end, Curve curve) =>
      curve.transform(((t - start) / (end - start)).clamp(0.0, 1.0));

  @override
  Widget build(BuildContext context) {
    final themeMode = ref.watch(themeProvider);
    final platformBrightness = MediaQuery.of(context).platformBrightness;
    final isDark =
        themeMode == ThemeMode.dark ||
        (themeMode == ThemeMode.system &&
            platformBrightness == Brightness.dark);

    final backgroundColor = isDark
        ? LifeFlowPalette.darkScaffold
        : LifeFlowPalette.lightScaffold;
    final textColor = isDark
        ? LifeFlowPalette.darkTextPrimary
        : LifeFlowPalette.lightTextPrimary;
    final brand = isDark
        ? LifeFlowPalette.brandEndDark
        : LifeFlowPalette.brandEnd;
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;

    SystemChrome.setSystemUIOverlayStyle(
      SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: isDark ? Brightness.light : Brightness.dark,
        systemNavigationBarColor: backgroundColor,
        systemNavigationBarIconBrightness: isDark
            ? Brightness.light
            : Brightness.dark,
      ),
    );

    const logoSize = 140.0;

    return Scaffold(
      backgroundColor: backgroundColor,
      body: AnimatedBuilder(
        animation: Listenable.merge([_intro, _loop]),
        builder: (context, _) {
          final t = reduceMotion ? 1.0 : _intro.value;
          final loop = reduceMotion ? 0.0 : _loop.value;

          // Logo: drops in (scale + small turn), then floats.
          final logoIn = _slice(t, 0.0, 0.45, Curves.easeOutBack);
          final logoFade = _slice(t, 0.0, 0.3, Curves.easeOut);
          final float = reduceMotion
              ? 0.0
              : math.sin(loop * math.pi * 2) *
                    5 *
                    _slice(t, 0.45, 0.7, Curves.easeOut);
          // Glow breathes behind the logo.
          final breathe = 0.5 + 0.5 * math.sin(loop * math.pi * 2);
          final glow = _slice(t, 0.15, 0.55, Curves.easeOut);
          // Rings start once the logo has landed.
          final ringsOn = _slice(t, 0.5, 0.8, Curves.easeOut);

          return Center(
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox(
                    width: logoSize * 2.1,
                    height: logoSize * 2.1,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        // Soft brand glow.
                        Opacity(
                          opacity: glow * (0.55 + 0.25 * breathe),
                          child: Container(
                            width: logoSize * 1.9,
                            height: logoSize * 1.9,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: RadialGradient(
                                colors: [
                                  brand.withValues(alpha: isDark ? 0.30 : 0.20),
                                  brand.withValues(alpha: 0),
                                ],
                              ),
                            ),
                          ),
                        ),
                        // Two ripples moving out from the logo.
                        if (!reduceMotion)
                          for (final offset in const [0.0, 0.5])
                            _Ripple(
                              progress: (loop + offset) % 1,
                              color: brand,
                              baseSize: logoSize * 0.95,
                              strength: ringsOn,
                            ),
                        Transform.translate(
                          offset: Offset(0, -float),
                          child: Opacity(
                            opacity: logoFade,
                            child: Transform.rotate(
                              angle: (1 - logoIn) * -0.18,
                              child: Transform.scale(
                                scale: 0.5 + 0.5 * logoIn,
                                child: Image.asset(
                                  AppBrand.logoAsset,
                                  width: logoSize,
                                  height: logoSize,
                                  fit: BoxFit.contain,
                                  excludeFromSemantics: true,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  // Name, letter by letter, in the logo's rainbow
                  // gradient (green → teal → blue → purple → magenta).
                  Semantics(
                    label: AppBrand.name,
                    excludeSemantics: true,
                    child: ShaderMask(
                      blendMode: BlendMode.srcIn,
                      shaderCallback: (bounds) =>
                          _nameGradient.createShader(bounds),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          for (final (i, ch)
                              in AppBrand.name.split('').indexed)
                            _letter(
                              ch,
                              _slice(
                                t,
                                0.35 + i * 0.035,
                                0.6 + i * 0.035,
                                Curves.easeOutCubic,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 4),
                  _rise(
                    _slice(t, 0.62, 0.85, Curves.easeOutCubic),
                    Text(
                      AppBrand.byline,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w500,
                        color: textColor.withValues(alpha: 0.7),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  _rise(
                    _slice(t, 0.72, 0.95, Curves.easeOutCubic),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 7,
                      ),
                      decoration: BoxDecoration(
                        color: brand.withValues(alpha: isDark ? 0.14 : 0.08),
                        borderRadius: BorderRadius.circular(99),
                      ),
                      child: Text(
                        'One app for money, tasks & life',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: textColor.withValues(alpha: 0.8),
                          letterSpacing: 0.2,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 40),
                  Opacity(
                    opacity: _slice(t, 0.85, 1.0, Curves.easeOut),
                    child: _Dots(progress: loop, color: brand),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  /// Same colours as the "LifeFlow" wordmark in the logo.
  static const _nameGradient = LinearGradient(
    colors: [
      Color(0xFF3FBF3F), // green
      Color(0xFF12B5A6), // teal
      Color(0xFF1E88E5), // blue
      Color(0xFF7B3FE4), // purple
      Color(0xFFC026D3), // magenta
    ],
  );

  /// One letter of the name. Painted white; the [ShaderMask] around the row
  /// fills it with [_nameGradient].
  Widget _letter(String ch, double p) {
    return Opacity(
      opacity: p,
      child: Transform.translate(
        offset: Offset(0, 14 * (1 - p)),
        child: Text(
          ch,
          style: const TextStyle(
            fontSize: 38,
            fontWeight: FontWeight.w800,
            color: Colors.white,
            letterSpacing: -0.5,
          ),
        ),
      ),
    );
  }

  Widget _rise(double p, Widget child) => Opacity(
    opacity: p,
    child: Transform.translate(offset: Offset(0, 12 * (1 - p)), child: child),
  );
}

/// A ring that grows out from the logo and fades.
class _Ripple extends StatelessWidget {
  final double progress;
  final Color color;
  final double baseSize;
  final double strength;

  const _Ripple({
    required this.progress,
    required this.color,
    required this.baseSize,
    required this.strength,
  });

  @override
  Widget build(BuildContext context) {
    final size = baseSize * (1 + progress * 0.9);
    return IgnorePointer(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(
            color: color.withValues(alpha: 0.35 * (1 - progress) * strength),
            width: 2,
          ),
        ),
      ),
    );
  }
}

/// Three dots that pulse one after another (loading).
class _Dots extends StatelessWidget {
  final double progress;
  final Color color;

  const _Dots({required this.progress, required this.color});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < 3; i++)
          Builder(
            builder: (_) {
              // Each dot peaks a third of a cycle after the previous one.
              final phase = ((progress * 2) - i * 0.18) % 1;
              final v = math.sin(phase * math.pi).clamp(0.0, 1.0);
              return Container(
                margin: const EdgeInsets.symmetric(horizontal: 4),
                width: 9,
                height: 9,
                transform: Matrix4.translationValues(0, -6 * v, 0),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.35 + 0.65 * v),
                  shape: BoxShape.circle,
                ),
              );
            },
          ),
      ],
    );
  }
}
