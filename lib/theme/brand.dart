import 'package:flutter/material.dart';

/// The Waha identity, shared with the kiosk and client apps: maroon on warm
/// surfaces, gold as a small accent, Poppins for Latin and Cairo for Arabic.
class AppColors {
  AppColors._();
  static const seed = Color(0xFF6B1A2A);
  static const primary = Color(0xFF9B4252);
  static const primarySoft = Color(0xFFF7E3E6);
  static const success = Color(0xFF2E7D32);
  static const gold = Color(0xFFE9C46A);

  /// Series colors for charts: maroon first, then hues kept apart in a fixed
  /// order (checked for color-blind separation on light and dark cards).
  static const chart = [
    Color(0xFFA8465A),
    Color(0xFF00948C),
    Color(0xFFC48712),
    Color(0xFF5571C4),
    Color(0xFFC2643A),
    Color(0xFF7C63B8),
    Color(0xFF4C8C3F),
    Color(0xFFC05FA0),
  ];
}

/// U+20C1, the Saudi riyal sign; drawn by the bundled SaudiRiyal font.
const riyalSign = '⃁';

const _fontFallback = ['Cairo', 'SaudiRiyal'];

/// In this app `surfaceContainerLowest` is the page behind the cards and
/// `surface` is the card itself.
ColorScheme _scheme(Brightness brightness) {
  final base = ColorScheme.fromSeed(seedColor: AppColors.seed, brightness: brightness);
  if (brightness == Brightness.light) {
    return base.copyWith(
      primary: AppColors.primary,
      onPrimary: Colors.white,
      primaryContainer: AppColors.primarySoft,
      onPrimaryContainer: const Color(0xFF5C1F2C),
      surface: Colors.white,
      onSurface: const Color(0xFF2A1A1D),
      onSurfaceVariant: const Color(0xFF7A6468),
      surfaceContainerLowest: const Color(0xFFFDF6F6),
      // Menus, dialogs and pickers stay clean white; table headings barely tinted.
      surfaceContainerLow: Colors.white,
      surfaceContainer: Colors.white,
      surfaceContainerHigh: Colors.white,
      surfaceContainerHighest: const Color(0xFFFAF1F2),
      outline: const Color(0xFFA98F94),
      outlineVariant: const Color(0xFFEBD9DC),
    );
  }
  return base.copyWith(
    primary: const Color(0xFFC46A7B),
    onPrimary: Colors.white,
    primaryContainer: const Color(0xFF3A2229),
    onPrimaryContainer: const Color(0xFFF7E3E6),
    surface: const Color(0xFF241A1D),
    onSurface: const Color(0xFFF6E9EB),
    onSurfaceVariant: const Color(0xFFB79CA1),
    surfaceContainerLowest: const Color(0xFF171112),
    surfaceContainerLow: const Color(0xFF241A1D),
    surfaceContainer: const Color(0xFF2A1F22),
    surfaceContainerHigh: const Color(0xFF2A1F22),
    surfaceContainerHighest: const Color(0xFF30242A),
    outline: const Color(0xFF8C7479),
    outlineVariant: const Color(0xFF3A2A2E),
  );
}

ThemeData buildTheme(Brightness brightness) {
  final scheme = _scheme(brightness);
  OutlineInputBorder soft(Color c, [double w = 1]) => OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide(color: c, width: w),
      );
  final menuShape = RoundedRectangleBorder(
    borderRadius: BorderRadius.circular(10),
    side: BorderSide(color: scheme.outlineVariant),
  );
  final menuColor = scheme.surfaceContainer;
  final menuStyle = MenuStyle(
    backgroundColor: WidgetStatePropertyAll(menuColor),
    surfaceTintColor: const WidgetStatePropertyAll(Colors.transparent),
    shape: WidgetStatePropertyAll(menuShape),
  );
  return ThemeData(
    useMaterial3: true,
    canvasColor: menuColor,
    popupMenuTheme: PopupMenuThemeData(
        color: menuColor, surfaceTintColor: Colors.transparent, shape: menuShape),
    menuTheme: MenuThemeData(style: menuStyle),
    dropdownMenuTheme: DropdownMenuThemeData(menuStyle: menuStyle),
    colorScheme: scheme,
    scaffoldBackgroundColor: scheme.surfaceContainerLowest,
    fontFamily: 'Poppins',
    fontFamilyFallback: _fontFallback,
    appBarTheme: AppBarTheme(
        backgroundColor: scheme.surface, surfaceTintColor: Colors.transparent),
    cardTheme: CardThemeData(
      elevation: 0,
      color: scheme.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: scheme.outlineVariant),
      ),
    ),
    // One look for every text field and drop-down in the app.
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: scheme.surface,
      border: soft(scheme.outlineVariant),
      enabledBorder: soft(scheme.outlineVariant),
      focusedBorder: soft(scheme.primary, 1.5),
      errorBorder: soft(scheme.error),
      focusedErrorBorder: soft(scheme.error, 1.5),
    ),
  );
}

/// Colors of the maroon sidebar, given to everything drawn inside it. There
/// `primary` is the selected text and `primaryContainer` the selected row.
ThemeData sidebarTheme(ThemeData app) {
  final dark = app.brightness == Brightness.dark;
  final surface = dark ? const Color(0xFF2A1216) : AppColors.seed;
  final scheme = app.colorScheme.copyWith(
    surface: surface,
    surfaceContainerHigh: surface,
    onSurface: const Color(0xFFFBEDEF),
    onSurfaceVariant: const Color(0xFFE0BEC5),
    primary: Colors.white,
    onPrimary: AppColors.seed,
    primaryContainer: dark ? const Color(0xFF7A3341) : AppColors.primary,
    onPrimaryContainer: Colors.white,
    outline: const Color(0xFFCB98A1),
    outlineVariant: Colors.white24,
    error: const Color(0xFFFFB4AB),
  );
  return app.copyWith(
    colorScheme: scheme,
    dividerTheme: const DividerThemeData(color: Colors.white24),
    iconTheme: IconThemeData(color: scheme.onSurface),
    textTheme: app.textTheme.apply(bodyColor: scheme.onSurface, displayColor: scheme.onSurface),
  );
}
