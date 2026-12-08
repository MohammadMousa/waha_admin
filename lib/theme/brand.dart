import 'package:flutter/material.dart';

/// The Waha identity, shared with the kiosk and client apps: maroon on warm
/// surfaces, gold as a small accent, Poppins for Latin and Cairo for Arabic.
class AppColors {
  AppColors._();
  static const seed = Color(0xFF6B1A2A);
  static const primary = Color(0xFF8F4952);
  static const primarySoft = Color(0xFFFFE9E9);
  static const success = Color(0xFF388E3C);
  /// The menu's own color, apart from the page theme.
  static const navigation = Color(0xFF0C4136);
  static const gold = Color(0xFFF2C45A);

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
      surface: const Color(0xFFF9EEED),
      onSurface: const Color(0xFF22191A),
      onSurfaceVariant: const Color(0xFF6F5B5D),
      surfaceContainerLowest: const Color(0xFFFFF8F7),
      // Menus, dialogs and pickers stay light, on the page color.
      surfaceContainerLow: const Color(0xFFFFF8F7),
      surfaceContainer: const Color(0xFFFFF8F7),
      surfaceContainerHigh: const Color(0xFFFFF8F7),
      surfaceContainerHighest: const Color(0xFFF3E3E3),
      outline: const Color(0xFF857374),
      outlineVariant: const Color(0xFFD9C3C5),
      error: const Color(0xFFC62828),
    );
  }
  return base.copyWith(
    primary: const Color(0xFFB9606F),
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

/// Letter spacing pulls Arabic's joined letters apart, so it is removed.
TextTheme _joined(TextTheme t) {
  TextStyle? s(TextStyle? x) => x?.copyWith(letterSpacing: 0);
  return t.copyWith(
    displayLarge: s(t.displayLarge), displayMedium: s(t.displayMedium),
    displaySmall: s(t.displaySmall), headlineLarge: s(t.headlineLarge),
    headlineMedium: s(t.headlineMedium), headlineSmall: s(t.headlineSmall),
    titleLarge: s(t.titleLarge), titleMedium: s(t.titleMedium),
    titleSmall: s(t.titleSmall), bodyLarge: s(t.bodyLarge),
    bodyMedium: s(t.bodyMedium), bodySmall: s(t.bodySmall),
    labelLarge: s(t.labelLarge), labelMedium: s(t.labelMedium),
    labelSmall: s(t.labelSmall),
  );
}

ThemeData buildTheme(Brightness brightness, {bool arabic = false}) {
  final theme = _theme(brightness);
  if (!arabic) return theme;
  // The localized defaults are merged on top by MaterialApp, so set them too.
  return theme.copyWith(
    textTheme: _joined(Typography.material2021().tall.merge(theme.textTheme)),
    primaryTextTheme: _joined(Typography.material2021().tall.merge(theme.primaryTextTheme)),
  );
}

ThemeData _theme(Brightness brightness) {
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
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: scheme.outlineVariant),
      ),
    ),
    segmentedButtonTheme: SegmentedButtonThemeData(
      style: ButtonStyle(
        backgroundColor: WidgetStateProperty.resolveWith((states) =>
            states.contains(WidgetState.selected) ? scheme.primary : scheme.primaryContainer),
        foregroundColor: WidgetStateProperty.resolveWith((states) =>
            states.contains(WidgetState.selected) ? scheme.onPrimary : scheme.primary),
        iconColor: WidgetStateProperty.resolveWith((states) =>
            states.contains(WidgetState.selected) ? scheme.onPrimary : scheme.primary),
        side: WidgetStatePropertyAll(BorderSide(color: scheme.primaryContainer, width: 3)),
        shape: const WidgetStatePropertyAll(StadiumBorder()),
      ),
    ),
    // Table headings small and muted, rows pink under the pointer.
    dataTableTheme: DataTableThemeData(
      headingTextStyle: TextStyle(
          fontFamily: 'Poppins',
          fontFamilyFallback: _fontFallback,
          fontSize: 11.5,
          fontWeight: FontWeight.w600,
          color: scheme.onSurfaceVariant),
      dataRowColor: WidgetStateProperty.resolveWith((states) =>
          states.contains(WidgetState.hovered) ? scheme.primaryContainer : null),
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

/// Colors of the green sidebar, given to everything drawn inside it. There
/// `primary` is the selected text and `primaryContainer` the selected row.
ThemeData sidebarTheme(ThemeData app) {
  const surface = AppColors.navigation;
  final scheme = app.colorScheme.copyWith(
    surface: surface,
    surfaceContainerHigh: surface,
    onSurface: const Color(0xFFE6F2EC),
    onSurfaceVariant: const Color(0xFFA9CCBD),
    // The selected entry: a faint white fill with gold text, icon and edge.
    primary: AppColors.gold,
    onPrimary: AppColors.navigation,
    primaryContainer: Colors.white.withValues(alpha: 0.14),
    onPrimaryContainer: AppColors.gold,
    outline: const Color(0xFF7FB09C),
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
