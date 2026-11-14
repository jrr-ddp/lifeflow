import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// LifeFlow design system — release refinement
/// Soft premium light theme + modern dark theme
/// Uses Inter typeface for a sharp, modern fintech feel.
///
/// Usage:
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

  // ---------- BRAND ACCENT ----------
  // Used for the add buttons, the selected nav-bar tab, Quick Add and other
  // highlight accents (and the home-screen widget badge in
  // res/drawable[-night]/widget_add_badge_background.xml).
  //
  // Light: "Slate Blue" — calm slate to bright blue on pale backgrounds.
  // Dark: "Deep Ocean" — the slate start sinks into dark surfaces, so dark mode
  // starts from navy and ends on sky blue to stay vivid.
  static const Color brandStart = Color(0xFF334155);
  static const Color brandEnd = Color(0xFF3B82F6);
  static const Color brandStartDark = Color(0xFF1E3A8A);
  static const Color brandEndDark = Color(0xFF0EA5E9);

  // Buttons: one brand blue across the app (white text stays readable).
  static const Color buttonLight = Color(0xFF2563EB);
  static const Color buttonDark = Color(0xFF2563EB);
  static const Color buttonTextDark = Color(0xFF7DD3FC);

  static bool _dark(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark;

  /// Brand gradient start for the current theme.
  static Color brandStartOf(BuildContext context) =>
      _dark(context) ? brandStartDark : brandStart;

  /// Brand gradient end for the current theme.
  static Color brandEndOf(BuildContext context) =>
      _dark(context) ? brandEndDark : brandEnd;

  /// Brand gradient (top-left to bottom-right) for the current theme.
  static LinearGradient brandGradientOf(BuildContext context) => LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [brandStartOf(context), brandEndOf(context)],
  );

  // ---------- LIGHT THEME ----------
  static const Color lightScaffold = Color(0xFFF5F7FB);
  static const Color lightSurface = Color(0xFFFFFFFF);
  static const Color lightElevated = Color(0xFFFFFFFF);
  static const Color lightBorder = Color(0xFFE2E8F0);

  static const Color lightTextPrimary = Color(0xFF172033);
  static const Color lightTextSecondary = Color(0xFF475569);
  static const Color lightTextMuted = Color(0xFF64748B);

  static const Color lightPrimary = Color(0xFF365F9B);
  static const Color lightSuccess = Color(0xFF237653);
  static const Color lightDanger = Color(0xFFB64141);
  static const Color lightWarning = Color(0xFF8A611E);
  static const Color lightPurple = Color(0xFF7057A3);

  // Light screen headers
  static const Color dashboardHeaderLight = Color(0xFFF5F7FB);
  static const Color billsHeaderLight = Color(0xFFF5F7FB);
  static const Color moneyHeaderLight = Color(0xFFF5F7FB);
  static const Color tasksHeaderLight = Color(0xFFF5F7FB);
  static const Color servicesHeaderLight = Color(0xFFF5F7FB);
  static const Color accountsHeaderLight = Color(0xFFF5F7FB);

  // Light feature cards
  static const Color incomeCardLight = Color(0xFFEDF7F1);
  static const Color expenseCardLight = Color(0xFFFCF0F0);
  static const Color balanceCardLight = Color(0xFFEDF3FC);
  static const Color rentCardLight = Color(0xFFFAF5EA);
  static const Color utilitiesCardLight = Color(0xFFF7F5ED);
  static const Color internetCardLight = Color(0xFFEFF5FA);
  static const Color taskCardLight = Color(0xFFF2F0FA);
  static const Color serviceCardLight = Color(0xFFF8F3EE);

  // Light icon backgrounds
  static const Color iconBlueLight = Color(0xFFDCE8F6);
  static const Color iconGreenLight = Color(0xFFDDEFE4);
  static const Color iconRedLight = Color(0xFFF3E0E0);
  static const Color iconAmberLight = Color(0xFFEEE4D3);
  static const Color iconPurpleLight = Color(0xFFE8E1F2);

  // ---------- DARK THEME ----------
  static const Color darkScaffold = Color(0xFF0F1726);
  static const Color darkBackground = Color(0xFF0F1726);
  static const Color darkHeader = Color(0xFF0F1726);
  static const Color darkSurface = Color(0xFF182335);
  static const Color darkElevated = Color(0xFF202E43);
  static const Color darkBorder = Color(0xFF334155);
  static const Color darkCard = Color(0xFF182335);
  static const Color darkElevatedCard = Color(0xFF202E43);

  static const Color darkTextPrimary = Color(0xFFF1F5F9);
  static const Color darkTextSecondary = Color(0xFFB8C5D6);
  static const Color darkTextMuted = Color(0xFF94A3B8);

  static const Color darkPrimary = Color(0xFF94BBFF);
  static const Color darkSuccess = Color(0xFF6DD4AA);
  static const Color darkDanger = Color(0xFFFF9C9C);
  static const Color darkWarning = Color(0xFFEDC777);
  static const Color darkPurple = Color(0xFFC0ABF0);
  static const Color darkError = Color(0xFFFF9C9C);

  // Dark icon backgrounds
  static const Color iconBlueDark = Color(0x1F94BBFF);
  static const Color iconGreenDark = Color(0x1F6DD4AA);
  static const Color iconRedDark = Color(0x1FFF9C9C);
  static const Color iconAmberDark = Color(0x1FEDC777);
  static const Color iconPurpleDark = Color(0x1FC0ABF0);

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

  static const LifeFlowScreenColors accountsLight = LifeFlowScreenColors(
    header: accountsHeaderLight,
    body: lightScaffold,
    card: lightSurface,
    elevatedCard: lightElevated,
  );

  static const LifeFlowScreenColors commonDark = LifeFlowScreenColors(
    header: darkHeader,
    body: darkScaffold,
    card: darkCard,
    elevatedCard: darkElevatedCard,
  );
}

class LifeFlowTheme {
  LifeFlowTheme._();

  static const double radius = 18;
  static const double buttonRadius = 14;
  static const double chipRadius = 999;

  static String get _fontFamily => GoogleFonts.inter().fontFamily!;

  static ThemeData get lightTheme {
    final base = ThemeData.light(useMaterial3: true);

    return base.copyWith(
      brightness: Brightness.light,
      scaffoldBackgroundColor: LifeFlowPalette.lightScaffold,
      colorScheme: const ColorScheme.light(
        primary: LifeFlowPalette.lightPrimary,
        secondary: LifeFlowPalette.lightPurple,
        surface: LifeFlowPalette.lightSurface,
        outline: LifeFlowPalette.lightTextMuted,
        outlineVariant: LifeFlowPalette.lightBorder,
        error: LifeFlowPalette.lightDanger,
        onPrimary: Colors.white,
        onSecondary: Colors.white,
        onSurface: LifeFlowPalette.lightTextPrimary,
        onError: Colors.white,
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: LifeFlowPalette.dashboardHeaderLight,
        foregroundColor: LifeFlowPalette.lightTextPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        centerTitle: false,
        titleTextStyle: TextStyle(
          fontFamily: _fontFamily,
          fontSize: 22,
          fontWeight: FontWeight.w700,
          color: LifeFlowPalette.lightTextPrimary,
          letterSpacing: -0.4,
        ),
      ),
      textTheme: _lightTextTheme.apply(fontFamily: _fontFamily),
      cardTheme: CardThemeData(
        color: LifeFlowPalette.lightSurface,
        elevation: 0,
        shadowColor: Colors.black.withValues(alpha: 0.04),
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
          horizontal: 16,
          vertical: 16,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: LifeFlowPalette.lightBorder),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: LifeFlowPalette.lightBorder),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(
            color: LifeFlowPalette.lightPrimary,
            width: 1.4,
          ),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: LifeFlowPalette.lightDanger),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(
            color: LifeFlowPalette.lightDanger,
            width: 1.4,
          ),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: LifeFlowPalette.buttonLight,
          foregroundColor: Colors.white,
          disabledBackgroundColor: LifeFlowPalette.lightBorder,
          elevation: 0,
          minimumSize: const Size(48, 48),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(buttonRadius),
          ),
          textStyle: TextStyle(
            fontFamily: _fontFamily,
            fontSize: 15,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          elevation: 0,
          backgroundColor: LifeFlowPalette.buttonLight,
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(buttonRadius),
          ),
          textStyle: TextStyle(
            fontFamily: _fontFamily,
            fontWeight: FontWeight.w700,
            fontSize: 16,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: LifeFlowPalette.buttonLight,
          side: BorderSide(
            color: LifeFlowPalette.buttonLight.withValues(alpha: 0.40),
            width: 1.3,
          ),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(buttonRadius),
          ),
          textStyle: TextStyle(
            fontFamily: _fontFamily,
            fontWeight: FontWeight.w700,
            fontSize: 16,
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: LifeFlowPalette.buttonLight,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          textStyle: TextStyle(
            fontFamily: _fontFamily,
            fontWeight: FontWeight.w700,
            fontSize: 14,
          ),
        ),
      ),
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: LifeFlowPalette.lightPrimary,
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
      iconTheme: const IconThemeData(
        color: LifeFlowPalette.lightTextPrimary,
        size: 22,
      ),
      listTileTheme: const ListTileThemeData(
        contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 2),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(16)),
        ),
        titleTextStyle: TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.w500,
          color: LifeFlowPalette.lightTextPrimary,
        ),
        subtitleTextStyle: TextStyle(
          fontSize: 13,
          color: LifeFlowPalette.lightTextSecondary,
        ),
      ),
      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: LifeFlowPalette.lightPrimary,
        circularTrackColor: LifeFlowPalette.lightBorder,
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return Colors.white;
          }
          return LifeFlowPalette.lightTextMuted;
        }),
        trackColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return LifeFlowPalette.lightPrimary;
          }
          return LifeFlowPalette.lightBorder;
        }),
        trackOutlineColor: WidgetStateProperty.all(Colors.transparent),
      ),
      checkboxTheme: CheckboxThemeData(
        fillColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return LifeFlowPalette.lightPrimary;
          }
          return Colors.transparent;
        }),
        checkColor: WidgetStateProperty.all(Colors.white),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(5)),
        side: const BorderSide(color: LifeFlowPalette.lightBorder, width: 1.5),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: LifeFlowPalette.lightSurface,
        indicatorColor: LifeFlowPalette.lightPrimary.withValues(alpha: 0.14),
        elevation: 0,
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return TextStyle(
            fontFamily: _fontFamily,
            fontSize: 12,
            fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
            color: selected
                ? LifeFlowPalette.lightPrimary
                : LifeFlowPalette.lightTextSecondary,
          );
        }),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return IconThemeData(
            color: selected
                ? LifeFlowPalette.lightPrimary
                : LifeFlowPalette.lightTextSecondary,
            size: 22,
          );
        }),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: LifeFlowPalette.lightElevated,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: LifeFlowPalette.lightSurface,
        contentTextStyle: TextStyle(
          fontFamily: _fontFamily,
          color: LifeFlowPalette.lightTextPrimary,
          fontSize: 14,
          fontWeight: FontWeight.w500,
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        elevation: 4,
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: LifeFlowPalette.lightElevated,
        surfaceTintColor: Colors.transparent,
        titleTextStyle: TextStyle(
          fontFamily: _fontFamily,
          fontSize: 20,
          fontWeight: FontWeight.w600,
          color: LifeFlowPalette.lightTextPrimary,
        ),
        contentTextStyle: TextStyle(
          fontFamily: _fontFamily,
          fontSize: 14,
          color: LifeFlowPalette.lightTextSecondary,
        ),
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(20)),
        ),
      ),
      // Legacy bottom nav (kept for any screens still using it)
      bottomNavigationBarTheme: const BottomNavigationBarThemeData(
        backgroundColor: LifeFlowPalette.lightSurface,
        selectedItemColor: LifeFlowPalette.lightPrimary,
        unselectedItemColor: LifeFlowPalette.lightTextSecondary,
        type: BottomNavigationBarType.fixed,
        elevation: 0,
        showUnselectedLabels: true,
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
        surface: LifeFlowPalette.darkSurface,
        outline: LifeFlowPalette.darkTextMuted,
        outlineVariant: LifeFlowPalette.darkBorder,
        error: LifeFlowPalette.darkDanger,
        onPrimary: LifeFlowPalette.darkScaffold,
        onSecondary: LifeFlowPalette.darkScaffold,
        onSurface: LifeFlowPalette.darkTextPrimary,
        onError: LifeFlowPalette.darkScaffold,
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: LifeFlowPalette.darkHeader,
        foregroundColor: LifeFlowPalette.darkTextPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        centerTitle: false,
        titleTextStyle: TextStyle(
          fontFamily: _fontFamily,
          fontSize: 22,
          fontWeight: FontWeight.w700,
          color: LifeFlowPalette.darkTextPrimary,
          letterSpacing: -0.4,
        ),
      ),
      textTheme: _darkTextTheme.apply(fontFamily: _fontFamily),
      cardTheme: CardThemeData(
        color: LifeFlowPalette.darkSurface,
        elevation: 0,
        shadowColor: Colors.black.withValues(alpha: 0.22),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radius),
          side: const BorderSide(color: LifeFlowPalette.darkBorder),
        ),
        margin: EdgeInsets.zero,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: LifeFlowPalette.darkSurface,
        hintStyle: const TextStyle(color: LifeFlowPalette.darkTextMuted),
        labelStyle: const TextStyle(color: LifeFlowPalette.darkTextSecondary),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 16,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: LifeFlowPalette.darkBorder),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: LifeFlowPalette.darkBorder),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(
            color: LifeFlowPalette.darkPrimary,
            width: 1.4,
          ),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: LifeFlowPalette.darkDanger),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(
            color: LifeFlowPalette.darkDanger,
            width: 1.4,
          ),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: LifeFlowPalette.buttonDark,
          foregroundColor: Colors.white,
          disabledBackgroundColor: LifeFlowPalette.darkBorder,
          elevation: 0,
          minimumSize: const Size(48, 48),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(buttonRadius),
          ),
          textStyle: TextStyle(
            fontFamily: _fontFamily,
            fontSize: 15,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          elevation: 0,
          backgroundColor: LifeFlowPalette.buttonDark,
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(buttonRadius),
          ),
          textStyle: TextStyle(
            fontFamily: _fontFamily,
            fontWeight: FontWeight.w700,
            fontSize: 16,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: LifeFlowPalette.buttonTextDark,
          side: BorderSide(
            color: LifeFlowPalette.buttonTextDark.withValues(alpha: 0.40),
            width: 1.3,
          ),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(buttonRadius),
          ),
          textStyle: TextStyle(
            fontFamily: _fontFamily,
            fontWeight: FontWeight.w700,
            fontSize: 16,
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: LifeFlowPalette.buttonTextDark,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          textStyle: TextStyle(
            fontFamily: _fontFamily,
            fontWeight: FontWeight.w700,
            fontSize: 14,
          ),
        ),
      ),
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: LifeFlowPalette.darkPrimary,
        foregroundColor: LifeFlowPalette.darkScaffold,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(22)),
        ),
      ),
      chipTheme: base.chipTheme.copyWith(
        backgroundColor: LifeFlowPalette.darkElevated,
        side: const BorderSide(color: LifeFlowPalette.darkBorder),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(chipRadius),
        ),
        labelStyle: const TextStyle(color: LifeFlowPalette.darkTextPrimary),
      ),
      dividerColor: LifeFlowPalette.darkBorder,
      iconTheme: const IconThemeData(
        color: LifeFlowPalette.darkTextPrimary,
        size: 22,
      ),
      listTileTheme: const ListTileThemeData(
        contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 2),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(16)),
        ),
        titleTextStyle: TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.w500,
          color: LifeFlowPalette.darkTextPrimary,
        ),
        subtitleTextStyle: TextStyle(
          fontSize: 13,
          color: LifeFlowPalette.darkTextSecondary,
        ),
      ),
      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: LifeFlowPalette.darkPrimary,
        circularTrackColor: LifeFlowPalette.darkBorder,
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return Colors.white;
          }
          return LifeFlowPalette.darkTextMuted;
        }),
        trackColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return LifeFlowPalette.darkPrimary;
          }
          return LifeFlowPalette.darkBorder;
        }),
        trackOutlineColor: WidgetStateProperty.all(Colors.transparent),
      ),
      checkboxTheme: CheckboxThemeData(
        fillColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return LifeFlowPalette.darkPrimary;
          }
          return Colors.transparent;
        }),
        checkColor: WidgetStateProperty.all(LifeFlowPalette.darkScaffold),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(5)),
        side: const BorderSide(color: LifeFlowPalette.darkBorder, width: 1.5),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: LifeFlowPalette.darkSurface,
        indicatorColor: LifeFlowPalette.darkPrimary.withValues(alpha: 0.18),
        elevation: 0,
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return TextStyle(
            fontFamily: _fontFamily,
            fontSize: 12,
            fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
            color: selected
                ? LifeFlowPalette.darkPrimary
                : LifeFlowPalette.darkTextSecondary,
          );
        }),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return IconThemeData(
            color: selected
                ? LifeFlowPalette.darkPrimary
                : LifeFlowPalette.darkTextSecondary,
            size: 22,
          );
        }),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: LifeFlowPalette.darkElevated,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: LifeFlowPalette.darkElevated,
        contentTextStyle: TextStyle(
          fontFamily: _fontFamily,
          color: LifeFlowPalette.darkTextPrimary,
          fontSize: 14,
          fontWeight: FontWeight.w500,
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        elevation: 4,
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: LifeFlowPalette.darkElevated,
        surfaceTintColor: Colors.transparent,
        titleTextStyle: TextStyle(
          fontFamily: _fontFamily,
          fontSize: 20,
          fontWeight: FontWeight.w600,
          color: LifeFlowPalette.darkTextPrimary,
        ),
        contentTextStyle: TextStyle(
          fontFamily: _fontFamily,
          fontSize: 14,
          color: LifeFlowPalette.darkTextSecondary,
        ),
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(20)),
        ),
      ),
      // Legacy bottom nav
      bottomNavigationBarTheme: const BottomNavigationBarThemeData(
        backgroundColor: LifeFlowPalette.darkSurface,
        selectedItemColor: LifeFlowPalette.darkPrimary,
        unselectedItemColor: LifeFlowPalette.darkTextSecondary,
        type: BottomNavigationBarType.fixed,
        elevation: 0,
        showUnselectedLabels: true,
      ),
    );
  }

  static const TextTheme _lightTextTheme = TextTheme(
    displayLarge: TextStyle(
      fontSize: 57,
      fontWeight: FontWeight.w700,
      color: LifeFlowPalette.lightTextPrimary,
      letterSpacing: -1.5,
    ),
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
    headlineSmall: TextStyle(
      fontSize: 24,
      fontWeight: FontWeight.w600,
      color: LifeFlowPalette.lightTextPrimary,
      letterSpacing: -0.3,
    ),
    titleLarge: TextStyle(
      fontSize: 20,
      fontWeight: FontWeight.w700,
      color: LifeFlowPalette.lightTextPrimary,
      letterSpacing: -0.1,
    ),
    titleMedium: TextStyle(
      fontSize: 17,
      fontWeight: FontWeight.w600,
      color: LifeFlowPalette.lightTextPrimary,
    ),
    titleSmall: TextStyle(
      fontSize: 15,
      fontWeight: FontWeight.w600,
      color: LifeFlowPalette.lightTextPrimary,
    ),
    bodyLarge: TextStyle(
      fontSize: 16,
      fontWeight: FontWeight.w400,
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
    labelSmall: TextStyle(
      fontSize: 12,
      fontWeight: FontWeight.w500,
      color: LifeFlowPalette.lightTextMuted,
      letterSpacing: 0.2,
    ),
  );

  static const TextTheme _darkTextTheme = TextTheme(
    displayLarge: TextStyle(
      fontSize: 57,
      fontWeight: FontWeight.w700,
      color: LifeFlowPalette.darkTextPrimary,
      letterSpacing: -1.5,
    ),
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
    headlineSmall: TextStyle(
      fontSize: 24,
      fontWeight: FontWeight.w600,
      color: LifeFlowPalette.darkTextPrimary,
      letterSpacing: -0.3,
    ),
    titleLarge: TextStyle(
      fontSize: 20,
      fontWeight: FontWeight.w700,
      color: LifeFlowPalette.darkTextPrimary,
      letterSpacing: -0.1,
    ),
    titleMedium: TextStyle(
      fontSize: 17,
      fontWeight: FontWeight.w600,
      color: LifeFlowPalette.darkTextPrimary,
    ),
    titleSmall: TextStyle(
      fontSize: 15,
      fontWeight: FontWeight.w600,
      color: LifeFlowPalette.darkTextPrimary,
    ),
    bodyLarge: TextStyle(
      fontSize: 16,
      fontWeight: FontWeight.w400,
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
    labelSmall: TextStyle(
      fontSize: 12,
      fontWeight: FontWeight.w500,
      color: LifeFlowPalette.darkTextMuted,
      letterSpacing: 0.2,
    ),
  );
}

/// Per-screen color helpers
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

  static LifeFlowScreenColors accounts(BuildContext context) {
    return Theme.of(context).brightness == Brightness.dark
        ? LifeFlowPalette.commonDark
        : LifeFlowPalette.accountsLight;
  }
}

/// Feature-specific card colors by module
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
        ? LifeFlowPalette.darkSurface
        : LifeFlowPalette.rentCardLight;
  }

  static Color utilitiesCard(BuildContext context) {
    return Theme.of(context).brightness == Brightness.dark
        ? LifeFlowPalette.darkSurface
        : LifeFlowPalette.utilitiesCardLight;
  }

  static Color internetCard(BuildContext context) {
    return Theme.of(context).brightness == Brightness.dark
        ? LifeFlowPalette.darkSurface
        : LifeFlowPalette.internetCardLight;
  }
}
