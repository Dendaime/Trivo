import 'package:material_ui/material_ui.dart';

/// Core color tokens inspired directly by the Trivo metallic chrome logo:
/// - Cuerpo (Body): Vibrant metallic Magenta / Crimson
/// - Mente (Mind): Metallic Cyan / Cobalt Blue
/// - Espíritu (Spirit): Metallic Emerald Green
/// - Chrome / Silver: Brushed metallic gradients adapting to Light & Dark modes
class TrivoColors {
  TrivoColors._();

  // Cuerpo (Red / Magenta)
  static const Color bodyPrimary = Color(0xFFE91E63);
  static const Color bodyBright = Color(0xFFFF3D7F);
  static const Color bodyDeep = Color(0xFFC2185B);

  // Mente (Blue / Cyan)
  static const Color mindPrimary = Color(0xFF0099DB);
  static const Color mindBright = Color(0xFF22C3F0);
  static const Color mindDeep = Color(0xFF0066B3);

  // Espíritu (Green / Emerald)
  static const Color spiritPrimary = Color(0xFF10B981);
  static const Color spiritBright = Color(0xFF2AD19A);
  static const Color spiritDeep = Color(0xFF058C5E);

  // Dark palette
  static const Color darkBackground = Color(0xFF0B0E14);
  static const Color darkSurface = Color(0xFF141923);
  static const Color darkSurfaceElevated = Color(0xFF1B2230);
  static const Color darkBorder = Color(0xFF2B3445);

  // Light palette
  static const Color lightBackground = Color(0xFFF5F7FA);
  static const Color lightSurface = Color(0xFFFFFFFF);
  static const Color lightSurfaceElevated = Color(0xFFEEF2F7);
  static const Color lightBorder = Color(0xFFD5DCE6);

  // Chrome gradients
  static const LinearGradient chromeGradientLight = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      Color(0xFFFFFFFF),
      Color(0xFFD4DBE5),
      Color(0xFF9AA5B4),
      Color(0xFFE8EDF3),
    ],
  );

  static const LinearGradient chromeGradientDark = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      Color(0xFFE5EAF2),
      Color(0xFF8C97A8),
      Color(0xFF434C5C),
      Color(0xFFBCC5D4),
    ],
  );

  static const LinearGradient bodyGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [bodyBright, bodyPrimary, bodyDeep],
  );

  static const LinearGradient mindGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [mindBright, mindPrimary, mindDeep],
  );

  static const LinearGradient spiritGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [spiritBright, spiritPrimary, spiritDeep],
  );
}

class TrivoTheme {
  TrivoTheme._();

  static ThemeData light() {
    final colorScheme = ColorScheme.fromSeed(
      seedColor: TrivoColors.mindPrimary,
      brightness: Brightness.light,
      surface: TrivoColors.lightSurface,
    ).copyWith(
      primary: TrivoColors.mindPrimary,
      secondary: TrivoColors.spiritPrimary,
      tertiary: TrivoColors.bodyPrimary,
      surface: TrivoColors.lightSurface,
      surfaceContainerHighest: TrivoColors.lightSurfaceElevated,
      outline: TrivoColors.lightBorder,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: TrivoColors.lightBackground,
      appBarTheme: const AppBarTheme(
        backgroundColor: TrivoColors.lightBackground,
        foregroundColor: Color(0xFF0F172A),
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
      ),
      cardTheme: CardThemeData(
        color: TrivoColors.lightSurface,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: TrivoColors.lightBorder, width: 1),
        ),
        margin: EdgeInsets.zero,
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: TrivoColors.lightSurface,
        indicatorColor: TrivoColors.mindPrimary.withValues(alpha: 0.14),
        elevation: 0,
        height: 68,
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return TextStyle(
            fontSize: 12,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            color: selected ? const Color(0xFF0F172A) : const Color(0xFF64748B),
          );
        }),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: TrivoColors.lightSurfaceElevated,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: TrivoColors.lightBorder),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: TrivoColors.lightBorder),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: TrivoColors.mindPrimary, width: 1.6),
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      ),
      dividerColor: TrivoColors.lightBorder,
    );
  }

  static ThemeData dark() {
    final colorScheme = ColorScheme.fromSeed(
      seedColor: TrivoColors.mindBright,
      brightness: Brightness.dark,
      surface: TrivoColors.darkSurface,
    ).copyWith(
      primary: TrivoColors.mindBright,
      secondary: TrivoColors.spiritBright,
      tertiary: TrivoColors.bodyBright,
      surface: TrivoColors.darkSurface,
      surfaceContainerHighest: TrivoColors.darkSurfaceElevated,
      outline: TrivoColors.darkBorder,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: TrivoColors.darkBackground,
      appBarTheme: const AppBarTheme(
        backgroundColor: TrivoColors.darkBackground,
        foregroundColor: Color(0xFFF8FAFC),
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
      ),
      cardTheme: CardThemeData(
        color: TrivoColors.darkSurface,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: TrivoColors.darkBorder, width: 1),
        ),
        margin: EdgeInsets.zero,
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: TrivoColors.darkSurface,
        indicatorColor: TrivoColors.mindBright.withValues(alpha: 0.18),
        elevation: 0,
        height: 68,
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return TextStyle(
            fontSize: 12,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            color: selected ? const Color(0xFFF8FAFC) : const Color(0xFF94A3B8),
          );
        }),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: TrivoColors.darkSurfaceElevated,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: TrivoColors.darkBorder),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: TrivoColors.darkBorder),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: TrivoColors.mindBright, width: 1.6),
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      ),
      dividerColor: TrivoColors.darkBorder,
    );
  }
}
