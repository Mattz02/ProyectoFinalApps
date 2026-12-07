import 'package:flutter/material.dart';

/// Material 3 dark mission theme and semantic cartography tokens.
abstract final class ExplorerTheme {
  static const Color background = Color(0xFF10141C);
  static const Color surfaceLowest = Color(0xFF141923);
  static const Color surface = Color(0xFF202631);
  static const Color surfaceHigh = Color(0xFF28303E);
  static const Color primaryCopper = Color(0xFFC87543);
  static const Color secondaryIceBlue = Color(0xFF76BBD8);
  static const Color textPrimary = Color(0xFFF1E9DF);
  static const Color textMuted = Color(0xFFB6C0CE);
  static const Color borderSubtle = Color(0xFF333C4D);
  static const Color controlOutline = Color(0xFF6E7B91);
  static const Color gridLine = Color(0xFF263040);
  static const Color errorRose = Color(0xFFF28B82);

  /// Hypothetical user expedition routes. Deliberately distinct from the
  /// copper historical traverse and the ice-blue waypoints; the route is
  /// also dashed and numbered so it is not identified by color alone.
  static const Color plannedRoute = Color(0xFFB9A7F5);

  static const TextStyle tabularStyle = TextStyle(
    fontFeatures: <FontFeature>[FontFeature.tabularFigures()],
  );

  static ThemeData dark() {
    const colorScheme = ColorScheme(
      brightness: Brightness.dark,
      primary: primaryCopper,
      onPrimary: background,
      primaryContainer: Color(0xFF5A3118),
      onPrimaryContainer: textPrimary,
      secondary: secondaryIceBlue,
      onSecondary: background,
      secondaryContainer: Color(0xFF1D3E4D),
      onSecondaryContainer: textPrimary,
      tertiary: Color(0xFFE0A96D),
      onTertiary: background,
      error: errorRose,
      onError: background,
      errorContainer: Color(0xFF4A2024),
      onErrorContainer: Color(0xFFFFDAD6),
      surface: surface,
      onSurface: textPrimary,
      onSurfaceVariant: textMuted,
      surfaceContainerLowest: surfaceLowest,
      surfaceContainerLow: Color(0xFF181D27),
      surfaceContainer: surface,
      surfaceContainerHigh: surfaceHigh,
      surfaceContainerHighest: Color(0xFF30394A),
      outline: controlOutline,
      outlineVariant: Color(0xFF273040),
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: background,
      appBarTheme: const AppBarTheme(
        backgroundColor: background,
        foregroundColor: textPrimary,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
      ),
      cardTheme: CardThemeData(
        color: surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: const BorderSide(color: borderSubtle),
        ),
      ),
      dividerTheme: const DividerThemeData(
        color: borderSubtle,
        thickness: 1,
        space: 1,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(48, 48),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(48, 48),
          side: const BorderSide(color: controlOutline),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        ),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(minimumSize: const Size(48, 48)),
      ),
    );
  }
}
