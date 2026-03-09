import 'package:flutter/material.dart';

/// LifeFlow design system
/// Soft premium light theme + modern dark theme
///
/// Suggested usage:
/// MaterialApp(
///   theme: LifeFlowTheme.lightTheme,
///   darkTheme: LifeFlowTheme.darkTheme,
///   themeMode: ThemeMode.system,
/// )

class LifeFlowScreenColors {
  final Color header;
  final Color body;
  final Color card;
  final Color elevatedCard;

  const LifeFlowScreenColors({
    required this.header,
    required this.body,
    required this.card,
    required this.elevatedCard,
  });
}

class LifeFlowPalette {
  LifeFlowPalette._();

  // ---------- LIGHT THEME ----------
  static const Color lightScaffold = Color(0xFFEEF1F4);
  static const Color lightSurface = Color(0xFFF8F7F4);
  static const Color lightElevated = Color(0xFFFFFFFF);
  static const Color lightBorder = Color(0xFFD7DDE4);

  static const Color lightTextPrimary = Color(0xFF111827);
  static const Color lightTextSecondary = Color(0xFF5B6472);
  static const Color lightTextMuted = Color(0xFF8B95A3);

  static const Color lightPrimary = Color(0xFF4A6FA5);
  static const Color lightSuccess = Color(0xFF5E8F78);
  static const Color lightDanger = Color(0xFFB86C6C);
  static const Color lightWarning = Color(0xFFB59A6A);
  static const Color lightPurple = Color(0xFF8C82B8);

  // Light screen headers
  static const Color dashboardHeaderLight = Color(0xFFDDE7EC);
  static const Color billsHeaderLight = Color(0xFFE7E2D6);
  static const Color moneyHeaderLight = Color(0xFFDEE8DD);
  static const Color tasksHeaderLight = Color(0xFFE6E0EC);
  static const Color servicesHeaderLight = Color(0xFFE8E1D9);

  // Light feature cards
  static const Color incomeCardLight = Color(0xFFDCEFE3);
  static const Color expenseCardLight = Color(0xFFF1DFDF);
  static const Color balanceCardLight = Color(0xFFDCE7F5);
  static const Color rentCardLight = Color(0xFFE9E2D0);
  static const Color utilitiesCardLight = Color(0xFFE7E6D8);
  static const Color internetCardLight = Color(0xFFDEE8F0);
  static const Color taskCardLight = Color(0xFFE5ECF4);
  static const Color serviceCardLight = Color(0xFFEEE6DE);

  // Light icon backgrounds
  static const Color iconBlueLight = Color(0xFFDCE8F6);
  static const Color iconGreenLight = Color(0xFFDDEFE4);
  static const Color iconRedLight = Color(0xFFF3E0E0);
  static const Color iconAmberLight = Color(0xFFEEE4D3);
  static const Color iconPurpleLight = Color(0xFFE8E1F2);

  // ---------- DARK THEME ----------
  static const Color darkScaffold = Color(0xFF0B1220);
  static const Color darkBackground = Color(0xFF0B1220);
  static const Color darkHeader = Color(0xFF101A2B);
  static const Color darkSurface = Color(0xFF162133);
  static const Color darkElevated = Color(0xFF1D2A3D);
  static const Color darkBorder = Color(0xFF2C3A4D);
  static const Color darkCard = Color(0xFF182537);
  static const Color darkElevatedCard = Color(0xFF223146);

  static const Color darkTextPrimary = Color(0xFFF3F6FA);
  static const Color darkTextSecondary = Color(0xFFA6B4C6);
  static const Color darkTextMuted = Color(0xFF7E8EA3);

  static const Color darkPrimary = Color(0xFF5B9CFF);
  static const Color darkSuccess = Color(0xFF34D3A2);
  static const Color darkDanger = Color(0xFFFF6B6B);
  static const Color darkWarning = Color(0xFFFFC85C);
  static const Color darkPurple = Color(0xFFB29CFF);
  static const Color darkError = Color(0xFFFF6B6B);

  // Dark icon backgrounds
  static const Color iconBlueDark = Color(0x1F5B9CFF);
  static const Color iconGreenDark = Color(0x1F34D3A2);
  static const Color iconRedDark = Color(0x1FFF6B6B);
  static const Color iconAmberDark = Color(0x1FFFC85C);
  static const Color iconPurpleDark = Color(0x1FB29CFF);

  static const LifeFlowScreenColors dashboardLight = LifeFlowScreenColors(
    header: dashboardHeaderLight,
    body: lightScaffold,
    card: lightSurface,
    elevatedCard: lightElevated,
  );

  static const LifeFlowScreenColors billsLight = LifeFlowScreenColors(
    header: billsHeaderLight,
    body: lightScaffold,
    card: lightSurface,
    elevatedCard: lightElevated,
  );

  static const LifeFlowScreenColors moneyLight = LifeFlowScreenColors(
    header: moneyHeaderLight,
    body: lightScaffold,
    card: lightSurface,
    elevatedCard: lightElevated,
  );

  static const LifeFlowScreenColors tasksLight = LifeFlowScreenColors(
    header: tasksHeaderLight,
    body: lightScaffold,
    card: lightSurface,
    elevatedCard: lightElevated,
  );

  static const LifeFlowScreenColors servicesLight = LifeFlowScreenColors(
    header: servicesHeaderLight,
    body: lightScaffold,
    card: lightSurface,
    elevatedCard: lightElevated,
  );

  static const LifeFlowScreenColors commonDark = LifeFlowScreenColors(
    header: darkHeader,
    body: darkBackground,
    card: darkCard,
    elevatedCard: darkElevatedCard,
  );
}

class LifeFlowTheme {
  LifeFlowTheme._();

  static const double radius = 24;
  static const double buttonRadius = 16;
  static const double chipRadius = 999;

  static ThemeData get lightTheme {
    final base = ThemeData.light(useMaterial3: true);

    return base.copyWith(
      brightness: Brightness.light,
      scaffoldBackgroundColor: LifeFlowPalette.lightScaffold,
      colorScheme: const ColorScheme.light(
        primary: LifeFlowPalette.lightPrimary,
        secondary: LifeFlowPalette.lightPurple,
        surface: LifeFlowPalette.lightSurface,
        error: LifeFlowPalette.lightDanger,
        onPrimary: Colors.white,
        onSecondary: Colors.white,
        onSurface: LifeFlowPalette.lightTextPrimary,
        onError: Colors.white,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: LifeFlowPalette.dashboardHeaderLight,
        foregroundColor: LifeFlowPalette.lightTextPrimary,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          fontSize: 28,
          fontWeight: FontWeight.w700,
          color: LifeFlowPalette.lightTextPrimary,
          letterSpacing: -0.4,
        ),
      ),
      textTheme: _lightTextTheme,
      cardTheme: CardThemeData(
        color: LifeFlowPalette.lightSurface,
        elevation: 0,
        shadowColor: Colors.black.withOpacity(0.04),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radius),
          side: const BorderSide(color: LifeFlowPalette.lightBorder),
        ),
        margin: EdgeInsets.zero,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: LifeFlowPalette.lightSurface,
        hintStyle: const TextStyle(color: LifeFlowPalette.lightTextMuted),
        labelStyle: const TextStyle(color: LifeFlowPalette.lightTextSecondary),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 18,
          vertical: 18,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(20),
          borderSide: const BorderSide(color: LifeFlowPalette.lightBorder),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(20),
          borderSide: const BorderSide(color: LifeFlowPalette.lightBorder),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(20),
          borderSide: const BorderSide(
            color: LifeFlowPalette.lightPrimary,
            width: 1.4,
          ),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(20),
          borderSide: const BorderSide(color: LifeFlowPalette.lightDanger),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          elevation: 0,
          backgroundColor: const Color(0xFF1F2937),
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(buttonRadius),
          ),
          textStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 16),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: LifeFlowPalette.lightTextPrimary,
          side: const BorderSide(color: LifeFlowPalette.lightBorder),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(buttonRadius),
          ),
          textStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 16),
        ),
      ),
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: Color(0xFF2F5D8A),
        foregroundColor: Colors.white,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(22)),
        ),
      ),
      chipTheme: base.chipTheme.copyWith(
        backgroundColor: LifeFlowPalette.lightElevated,
        side: const BorderSide(color: LifeFlowPalette.lightBorder),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(chipRadius),
        ),
        labelStyle: const TextStyle(color: LifeFlowPalette.lightTextPrimary),
      ),
      dividerColor: LifeFlowPalette.lightBorder,
      bottomNavigationBarTheme: const BottomNavigationBarThemeData(
        backgroundColor: LifeFlowPalette.lightElevated,
        selectedItemColor: LifeFlowPalette.lightPrimary,
        unselectedItemColor: LifeFlowPalette.lightTextSecondary,
        type: BottomNavigationBarType.fixed,
        elevation: 0,
        showUnselectedLabels: true,
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: LifeFlowPalette.lightElevated,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: LifeFlowPalette.lightTextPrimary,
        contentTextStyle: const TextStyle(color: Colors.white),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: LifeFlowPalette.lightElevated,
        indicatorColor: LifeFlowPalette.lightPrimary.withOpacity(0.14),
        height: 72,
        elevation: 0,
        iconTheme: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return const IconThemeData(
              color: LifeFlowPalette.lightPrimary,
              size: 24,
            );
          }
          return const IconThemeData(
            color: LifeFlowPalette.lightTextSecondary,
            size: 24,
          );
        }),
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return const TextStyle(
              color: LifeFlowPalette.lightPrimary,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            );
          }
          return const TextStyle(
            color: LifeFlowPalette.lightTextSecondary,
            fontSize: 12,
            fontWeight: FontWeight.w500,
          );
        }),
      ),
    );
  }

  static ThemeData get darkTheme {
    final base = ThemeData.dark(useMaterial3: true);

    return base.copyWith(
      brightness: Brightness.dark,
      scaffoldBackgroundColor: LifeFlowPalette.darkScaffold,
      colorScheme: const ColorScheme.dark(
        primary: LifeFlowPalette.darkPrimary,
        secondary: LifeFlowPalette.darkPurple,
        surface: LifeFlowPalette.darkCard,
        error: LifeFlowPalette.darkError,
        onPrimary: Colors.white,
        onSecondary: Colors.white,
        onSurface: LifeFlowPalette.darkTextPrimary,
        onError: Colors.white,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: LifeFlowPalette.darkHeader,
        foregroundColor: LifeFlowPalette.darkTextPrimary,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          fontSize: 28,
          fontWeight: FontWeight.w700,
          color: LifeFlowPalette.darkTextPrimary,
          letterSpacing: -0.4,
        ),
      ),
      textTheme: _darkTextTheme,
      cardTheme: CardThemeData(
        color: LifeFlowPalette.darkCard,
        elevation: 0,
        shadowColor: Colors.black.withOpacity(0.32),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radius),
          side: const BorderSide(color: LifeFlowPalette.darkBorder),
        ),
        margin: EdgeInsets.zero,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: LifeFlowPalette.darkCard,
        hintStyle: const TextStyle(color: LifeFlowPalette.darkTextMuted),
        labelStyle: const TextStyle(color: LifeFlowPalette.darkTextSecondary),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 18,
          vertical: 18,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(20),
          borderSide: const BorderSide(color: LifeFlowPalette.darkBorder),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(20),
          borderSide: const BorderSide(color: LifeFlowPalette.darkBorder),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(20),
          borderSide: const BorderSide(
            color: LifeFlowPalette.darkPrimary,
            width: 1.4,
          ),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(20),
          borderSide: const BorderSide(color: LifeFlowPalette.darkDanger),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          elevation: 0,
          backgroundColor: LifeFlowPalette.darkPrimary,
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(buttonRadius),
          ),
          textStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 16),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: LifeFlowPalette.darkTextPrimary,
          side: const BorderSide(color: LifeFlowPalette.darkBorder),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(buttonRadius),
          ),
          textStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 16),
        ),
      ),
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: LifeFlowPalette.darkPrimary,
        foregroundColor: Colors.white,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(22)),
        ),
      ),
      chipTheme: base.chipTheme.copyWith(
        backgroundColor: LifeFlowPalette.darkElevatedCard,
        side: const BorderSide(color: LifeFlowPalette.darkBorder),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(chipRadius),
        ),
        labelStyle: const TextStyle(color: LifeFlowPalette.darkTextPrimary),
      ),
      dividerColor: LifeFlowPalette.darkBorder,
      bottomNavigationBarTheme: const BottomNavigationBarThemeData(
        backgroundColor: LifeFlowPalette.darkSurface,
        selectedItemColor: LifeFlowPalette.darkPrimary,
        unselectedItemColor: LifeFlowPalette.darkTextSecondary,
        type: BottomNavigationBarType.fixed,
        elevation: 0,
        showUnselectedLabels: true,
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: LifeFlowPalette.darkElevatedCard,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: LifeFlowPalette.darkElevatedCard,
        contentTextStyle: const TextStyle(
          color: LifeFlowPalette.darkTextPrimary,
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: LifeFlowPalette.darkCard,
        indicatorColor: LifeFlowPalette.darkPrimary.withOpacity(0.22),
        height: 72,
        elevation: 0,
        iconTheme: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return const IconThemeData(
              color: LifeFlowPalette.darkPrimary,
              size: 24,
            );
          }
          return const IconThemeData(
            color: LifeFlowPalette.darkTextSecondary,
            size: 24,
          );
        }),
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return const TextStyle(
              color: LifeFlowPalette.darkPrimary,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            );
          }
          return const TextStyle(
            color: LifeFlowPalette.darkTextSecondary,
            fontSize: 12,
            fontWeight: FontWeight.w500,
          );
        }),
      ),
    );
  }

  static const TextTheme _lightTextTheme = TextTheme(
    headlineLarge: TextStyle(
      fontSize: 32,
      fontWeight: FontWeight.w700,
      color: LifeFlowPalette.lightTextPrimary,
      letterSpacing: -0.5,
    ),
    headlineMedium: TextStyle(
      fontSize: 28,
      fontWeight: FontWeight.w700,
      color: LifeFlowPalette.lightTextPrimary,
      letterSpacing: -0.4,
    ),
    titleLarge: TextStyle(
      fontSize: 20,
      fontWeight: FontWeight.w700,
      color: LifeFlowPalette.lightTextPrimary,
    ),
    titleMedium: TextStyle(
      fontSize: 18,
      fontWeight: FontWeight.w600,
      color: LifeFlowPalette.lightTextPrimary,
    ),
    bodyLarge: TextStyle(
      fontSize: 16,
      fontWeight: FontWeight.w500,
      color: LifeFlowPalette.lightTextPrimary,
    ),
    bodyMedium: TextStyle(
      fontSize: 14,
      fontWeight: FontWeight.w400,
      color: LifeFlowPalette.lightTextSecondary,
    ),
    bodySmall: TextStyle(
      fontSize: 12,
      fontWeight: FontWeight.w400,
      color: LifeFlowPalette.lightTextMuted,
    ),
    labelLarge: TextStyle(
      fontSize: 14,
      fontWeight: FontWeight.w600,
      color: LifeFlowPalette.lightTextPrimary,
    ),
    labelMedium: TextStyle(
      fontSize: 12,
      fontWeight: FontWeight.w500,
      color: LifeFlowPalette.lightTextSecondary,
    ),
  );

  static const TextTheme _darkTextTheme = TextTheme(
    headlineLarge: TextStyle(
      fontSize: 32,
      fontWeight: FontWeight.w700,
      color: LifeFlowPalette.darkTextPrimary,
      letterSpacing: -0.5,
    ),
    headlineMedium: TextStyle(
      fontSize: 28,
      fontWeight: FontWeight.w700,
      color: LifeFlowPalette.darkTextPrimary,
      letterSpacing: -0.4,
    ),
    titleLarge: TextStyle(
      fontSize: 20,
      fontWeight: FontWeight.w700,
      color: LifeFlowPalette.darkTextPrimary,
    ),
    titleMedium: TextStyle(
      fontSize: 18,
      fontWeight: FontWeight.w600,
      color: LifeFlowPalette.darkTextPrimary,
    ),
    bodyLarge: TextStyle(
      fontSize: 16,
      fontWeight: FontWeight.w500,
      color: LifeFlowPalette.darkTextPrimary,
    ),
    bodyMedium: TextStyle(
      fontSize: 14,
      fontWeight: FontWeight.w400,
      color: LifeFlowPalette.darkTextSecondary,
    ),
    bodySmall: TextStyle(
      fontSize: 12,
      fontWeight: FontWeight.w400,
      color: LifeFlowPalette.darkTextMuted,
    ),
    labelLarge: TextStyle(
      fontSize: 14,
      fontWeight: FontWeight.w600,
      color: LifeFlowPalette.darkTextPrimary,
    ),
    labelMedium: TextStyle(
      fontSize: 12,
      fontWeight: FontWeight.w500,
      color: LifeFlowPalette.darkTextSecondary,
    ),
  );
}

/// Helper methods for screen-specific colors
class LifeFlowScreenTheme {
  LifeFlowScreenTheme._();

  static LifeFlowScreenColors dashboard(BuildContext context) {
    return Theme.of(context).brightness == Brightness.dark
        ? LifeFlowPalette.commonDark
        : LifeFlowPalette.dashboardLight;
  }

  static LifeFlowScreenColors bills(BuildContext context) {
    return Theme.of(context).brightness == Brightness.dark
        ? LifeFlowPalette.commonDark
        : LifeFlowPalette.billsLight;
  }

  static LifeFlowScreenColors money(BuildContext context) {
    return Theme.of(context).brightness == Brightness.dark
        ? LifeFlowPalette.commonDark
        : LifeFlowPalette.moneyLight;
  }

  static LifeFlowScreenColors tasks(BuildContext context) {
    return Theme.of(context).brightness == Brightness.dark
        ? LifeFlowPalette.commonDark
        : LifeFlowPalette.tasksLight;
  }

  static LifeFlowScreenColors services(BuildContext context) {
    return Theme.of(context).brightness == Brightness.dark
        ? LifeFlowPalette.commonDark
        : LifeFlowPalette.servicesLight;
  }
}

/// Example reusable card colors by module
class LifeFlowFeatureColors {
  LifeFlowFeatureColors._();

  static Color incomeCard(BuildContext context) {
    return Theme.of(context).brightness == Brightness.dark
        ? LifeFlowPalette.iconGreenDark
        : LifeFlowPalette.incomeCardLight;
  }

  static Color expenseCard(BuildContext context) {
    return Theme.of(context).brightness == Brightness.dark
        ? LifeFlowPalette.iconRedDark
        : LifeFlowPalette.expenseCardLight;
  }

  static Color balanceCard(BuildContext context) {
    return Theme.of(context).brightness == Brightness.dark
        ? LifeFlowPalette.iconBlueDark
        : LifeFlowPalette.balanceCardLight;
  }

  static Color rentCard(BuildContext context) {
    return Theme.of(context).brightness == Brightness.dark
        ? LifeFlowPalette.darkCard
        : LifeFlowPalette.rentCardLight;
  }

  static Color utilitiesCard(BuildContext context) {
    return Theme.of(context).brightness == Brightness.dark
        ? LifeFlowPalette.darkCard
        : LifeFlowPalette.utilitiesCardLight;
  }

  static Color internetCard(BuildContext context) {
    return Theme.of(context).brightness == Brightness.dark
        ? LifeFlowPalette.darkCard
        : LifeFlowPalette.internetCardLight;
  }
}
