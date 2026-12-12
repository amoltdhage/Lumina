import 'package:flutter/material.dart';

/// Bioluminescent Neural Aesthetic design tokens for Android / Flutter.
class LuminaColors {
  static const voidCanvas = Color(0xFF000000);
  static const voidElevated = Color(0xFF0A0A0F);
  static const voidHighlight = Color(0xFF141420);

  static const axonBlueStart = Color(0xFF00D4FF);
  static const axonBlueEnd = Color(0xFF0066FF);
  static const dendriteVioletStart = Color(0xFFA855F7);
  static const dendriteVioletEnd = Color(0xFF7C3AED);
  static const synapseGoldStart = Color(0xFFFDE047);
  static const synapseGoldEnd = Color(0xFFF59E0B);
  static const myelinGreenStart = Color(0xFF22C55E);
  static const myelinGreenEnd = Color(0xFF16A34A);
  static const glutamateRed = Color(0xFFEF4444);

  static const thoughtPrimary = Color(0xFFF8FAFC);
  static const thoughtSecondary = Color(0xFF94A3B8);
  static const thoughtMuted = Color(0xFF64748B);
  static const glassStroke = Color(0x1FFFFFFF);
}

ThemeData buildLuminaTheme() {
  return ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    scaffoldBackgroundColor: LuminaColors.voidCanvas,
    colorScheme: const ColorScheme.dark(
      surface: LuminaColors.voidElevated,
      primary: LuminaColors.axonBlueStart,
      secondary: LuminaColors.dendriteVioletStart,
      tertiary: LuminaColors.synapseGoldEnd,
      error: LuminaColors.glutamateRed,
      onSurface: LuminaColors.thoughtPrimary,
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: LuminaColors.voidCanvas,
      foregroundColor: LuminaColors.thoughtPrimary,
      elevation: 0,
    ),
    cardTheme: CardThemeData(
      color: LuminaColors.voidElevated,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: const BorderSide(color: LuminaColors.glassStroke),
      ),
    ),
  );
}
