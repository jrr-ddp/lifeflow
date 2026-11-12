import '../../core/branding/app_brand.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lifeflow/app/theme/lifeflow_theme.dart';
import 'package:lifeflow/app/theme/theme_provider.dart';

/// THEMED SPLASH SCREEN - CORRECTED VERSION
/// - Properly detects theme from ThemeProvider
/// - Shows only ONE splash screen
/// - Uses your actual app icon

class ThemedSplashScreen extends ConsumerStatefulWidget {
  const ThemedSplashScreen({super.key});

  @override
  ConsumerState<ThemedSplashScreen> createState() => _ThemedSplashScreenState();
}

class _ThemedSplashScreenState extends ConsumerState<ThemedSplashScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _fadeAnimation;
  late Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();

    _controller = AnimationController(
      duration: const Duration(milliseconds: 1500),
      vsync: this,
    );

    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.0, 0.65, curve: Curves.easeOut),
      ),
    );

    _scaleAnimation = Tween<double>(begin: 0.85, end: 1.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.0, 0.65, curve: Curves.easeOutBack),
      ),
    );

    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // PROPER THEME DETECTION
    // Use themeProvider instead of MediaQuery for more reliable detection
    final themeMode = ref.watch(themeProvider);
    final platformBrightness = MediaQuery.of(context).platformBrightness;

    // Determine if dark mode based on theme setting
    final isDark =
        themeMode == ThemeMode.dark ||
        (themeMode == ThemeMode.system &&
            platformBrightness == Brightness.dark);

    // THEME COLORS
    final backgroundColor = isDark
        ? LifeFlowPalette
              .darkScaffold // #0B1220
        : LifeFlowPalette.lightScaffold; // #EEF1F4

    final textColor = isDark
        ? LifeFlowPalette.darkTextPrimary
        : LifeFlowPalette.lightTextPrimary;

    final accentColor = isDark
        ? LifeFlowPalette.darkPrimary
        : LifeFlowPalette.lightPrimary;

    // SET STATUS BAR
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

    return Scaffold(
      backgroundColor: backgroundColor,
      body: AnimatedBuilder(
        animation: _controller,
        builder: (context, child) {
          return Center(
            child: FadeTransition(
              opacity: _fadeAnimation,
              child: ScaleTransition(
                scale: _scaleAnimation,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    LifeFlowBrand(
                      logoSize: 152,
                      nameSize: 36,
                      foregroundColor: textColor,
                    ),
                    const SizedBox(height: 12),

                    // TAGLINE
                    Text(
                      'One app for money, tasks & life',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w400,
                        color: textColor.withValues(alpha: 0.65),
                        letterSpacing: 0.2,
                      ),
                    ),

                    const SizedBox(height: 48),

                    // LOADING INDICATOR
                    SizedBox(
                      width: 32,
                      height: 32,
                      child: CircularProgressIndicator(
                        strokeWidth: 3,
                        valueColor: AlwaysStoppedAnimation<Color>(accentColor),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
