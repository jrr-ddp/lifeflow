import 'package:flutter/material.dart';

/// Display branding only. Package, billing and Firebase IDs stay separate.
class AppBrand {
  AppBrand._();

  static const name = 'LifeFlow';
  static const byline = 'by WaterMelon';
  static const fullName = 'LifeFlow by WaterMelon';
  static const logoAsset = 'assets/icon/app_icon.png';

  /// The launcher icon itself (drop on its soft gradient), square — clip it
  /// with rounded corners where it's shown as an app tile.
  static const appIconAsset = 'assets/icon/play_store_icon.png';

  /// Logo colours in order: green, teal, blue, purple, magenta.
  static const rainbow = [
    Color(0xFF3FBF3F),
    Color(0xFF12B5A6),
    Color(0xFF1E88E5),
    Color(0xFF7B3FE4),
    Color(0xFFC026D3),
  ];

  /// Gradient of the "LifeFlow" wordmark in the logo.
  static const nameGradient = LinearGradient(colors: rainbow);
}

/// Shared logo and wordmark for splash, welcome and About screens.
class LifeFlowBrand extends StatelessWidget {
  final double logoSize;
  final double nameSize;
  final Color? foregroundColor;

  const LifeFlowBrand({
    super.key,
    this.logoSize = 112,
    this.nameSize = 32,
    this.foregroundColor,
  });

  @override
  Widget build(BuildContext context) {
    final foreground = foregroundColor ??
        Theme.of(context).colorScheme.onSurface;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Image.asset(
          AppBrand.logoAsset,
          width: logoSize,
          height: logoSize,
          fit: BoxFit.contain,
          excludeFromSemantics: true,
        ),
        const SizedBox(height: 16),
        Text(
          AppBrand.name,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: nameSize,
            fontWeight: FontWeight.w700,
            color: foreground,
            letterSpacing: -0.5,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          AppBrand.byline,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w500,
            color: foreground.withValues(alpha: 0.75),
          ),
        ),
      ],
    );
  }
}
