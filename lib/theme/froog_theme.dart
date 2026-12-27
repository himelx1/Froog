import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Exact Figma-dark design system tokens for Froog (dark theme only).
class FroogTheme {
  FroogTheme._();

  // Surfaces
  static const Color canvasVoid = Color(0xFF1E1E1E);
  static const Color surface = Color(0xFF2C2C2C);
  static const Color surfaceElevated = Color(0xFF383838);
  static const Color surfaceHover = Color(0xFF424242);
  static const Color border = Color(0xFF444444);
  static const Color borderSubtle = Color(0xFF363636);

  // Accents
  static const Color accent = Color(0xFF0D99FF);
  static const Color accentSoft = Color(0x330D99FF);
  static const Color frameLabel = Color(0xFF9E9E9E);
  static const Color danger = Color(0xFFF24822);
  static const Color success = Color(0xFF14AE5C);
  static const Color warning = Color(0xFFFFCD29);

  // Text
  static const Color textPrimary = Color(0xFFFFFFFF);
  static const Color textSecondary = Color(0xFFB3B3B3);
  static const Color textMuted = Color(0xFF7A7A7A);

  // Radii (crisp Figma geometry, not bubbly)
  static const double rSmall = 4.0;
  static const double rMedium = 6.0;
  static const double rLarge = 8.0;

  // Compact mobile bar heights
  static const double topBarHeight = 44.0;
  static const double bottomBarHeight = 50.0;

  static TextStyle uiText({
    double size = 11.5,
    FontWeight weight = FontWeight.w400,
    Color color = textPrimary,
    double? height,
  }) {
    try {
      return GoogleFonts.poppins(
        fontSize: size,
        fontWeight: weight,
        color: color,
        height: height,
      );
    } catch (_) {
      return TextStyle(
        fontSize: size,
        fontWeight: weight,
        color: color,
        height: height,
      );
    }
  }

  static TextStyle numText({
    double size = 11.0,
    FontWeight weight = FontWeight.w500,
    Color color = textPrimary,
  }) {
    try {
      return GoogleFonts.poppins(
        fontSize: size,
        fontWeight: weight,
        color: color,
        fontFeatures: const [FontFeature.tabularFigures()],
      );
    } catch (_) {
      return TextStyle(
        fontSize: size,
        fontWeight: weight,
        color: color,
        fontFeatures: const [FontFeature.tabularFigures()],
      );
    }
  }

  static ThemeData buildDarkTheme() {
    final baseText = GoogleFonts.poppinsTextTheme(ThemeData.dark().textTheme);
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      scaffoldBackgroundColor: canvasVoid,
      canvasColor: surface,
      colorScheme: const ColorScheme.dark(
        primary: accent,
        secondary: accent,
        surface: surface,
        error: danger,
        onPrimary: textPrimary,
        onSurface: textPrimary,
      ),
      textTheme: baseText.apply(
        bodyColor: textPrimary,
        displayColor: textPrimary,
      ),
      dividerColor: border,
      dividerTheme: const DividerThemeData(
        color: border,
        thickness: 1,
        space: 1,
      ),
      iconTheme: const IconThemeData(
        color: textSecondary,
        size: 18,
      ),
      tooltipTheme: TooltipThemeData(
        decoration: BoxDecoration(
          color: const Color(0xFF141414),
          borderRadius: BorderRadius.circular(rSmall),
          border: Border.all(color: border, width: 1),
        ),
        textStyle: const TextStyle(color: textPrimary, fontSize: 11),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: surfaceElevated,
        contentTextStyle: const TextStyle(color: textPrimary, fontSize: 12),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(rMedium),
          side: const BorderSide(color: border, width: 1),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(rLarge),
          side: const BorderSide(color: border, width: 1),
        ),
      ),
    );
  }
}
