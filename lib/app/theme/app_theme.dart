import 'package:flutter/material.dart';
import 'lifeflow_theme.dart';

/// Compatibility facade for screens using the original theme entry point.
class AppTheme {
  static ThemeData get lightTheme => LifeFlowTheme.lightTheme;
  static ThemeData get darkTheme => LifeFlowTheme.darkTheme;
}
