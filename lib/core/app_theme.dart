import 'dart:ui' show FontFeature;
import 'package:flutter/material.dart';
import 'constants.dart';

/// Concept: Crisp Cobalt Design System (Google Stitch Canvas).
/// Single source of truth for colors, typography, surfaces, and card decorations.
class AppTheme {
  AppTheme._();

  // Crisp Cobalt Canvas, Surfaces & Borders
  static const Color canvasBackground = Color(0xFFF4F7FB); // Crisp Ice Canvas
  static const Color cardSurface = Colors.white; // Pure White Cards
  static const Color cloudSurface = Color(0xFFEEF2F8); // Soft Slate-Ice Inset
  static const Color borderSubtle = Color(0xFFE2E8F0); // 1px Hairline Line

  // Brand & Contrast Cobalt Palette
  static const Color cobalt = Color(0xFF1D4ED8); // Primary Crisp Cobalt
  static const Color cobaltDeep = Color(0xFF1E3A8A); // Deep Cobalt
  static const Color cobaltSoft = Color(0xFFDBEAFE); // Soft Cobalt Tint
  static const Color onCobaltSoft = Color(0xFF1E40AF); // Cobalt Ink on Soft Tint
  static const Color cobaltBorder = Color(0xFFBFDBFE); // Soft Cobalt Border

  // Neutral Ink Scale
  static const Color obsidian = Color(0xFF0F172A); // Deep Slate Ink
  static const Color obsidianLight = Color(0xFF1E293B);
  static const Color textPrimary = Color(0xFF0F172A);
  static const Color textSecondary = Color(0xFF475569);
  static const Color textMuted = Color(0xFF64748B);

  // Semantic Highlight Aliases (mapped cleanly to Crisp Cobalt System)
  static const Color accentTeal = cobalt;
  static const Color accentTealLight = Color(0xFF93C5FD);
  static const Color accentTealDark = cobaltDeep;
  static const Color accentTealSurface = Color(0xFFEFF6FF);
  static const Color accentTealBorder = cobaltBorder;
  static const Color accentTealPill = cobaltSoft;
  static const Color accentSaffron = cobalt;
  static const Color saffronSurface = Color(0xFFFEF2F2);
  static const Color saffronBorder = Color(0xFFFECACA);

  // Legacy aliases kept mapped cleanly
  static const Color primaryNavy = cobalt;
  static const Color primaryRoyal = cobaltDeep;
  static const Color lightBackground = canvasBackground;

  // Transit Stepper & Semantic Status Colors
  static const Color originGreen = Color(0xFF047857);
  static const Color destRed = Color(0xFFB91C1C);
  static const Color emeraldSuccessBg = Color(0xFFECFDF5);
  static const Color emeraldSuccessBorder = Color(0xFFA7F3D0);
  static const Color emeraldSuccessText = Color(0xFF047857);

  // Official Transit Mode Colors (Concept: Crisp Cobalt)
  static const Color metroColor = Color(0xFF2563EB); // Metro Cobalt
  static const Color brtsColor = Color(0xFFB91C1C); // BRTS Crimson
  static const Color amtsColor = Color(0xFF047857); // AMTS Forest Emerald

  /// Canonical Crisp Cobalt color for any transit mode.
  static Color modeColor(TransitType type) {
    switch (type) {
      case TransitType.metro:
        return metroColor;
      case TransitType.brts:
        return brtsColor;
      case TransitType.amts:
        return amtsColor;
      case TransitType.all:
        return cobalt;
    }
  }

  /// Tabular numeric readout text style for bus numbers, fares, times, and stop counts.
  static TextStyle tabularNumberStyle({
    double fontSize = 14,
    Color color = obsidian,
    FontWeight fontWeight = FontWeight.w700,
    double? height,
    double? letterSpacing,
  }) {
    return TextStyle(
      fontSize: fontSize,
      fontWeight: fontWeight,
      color: color,
      height: height,
      letterSpacing: letterSpacing,
      fontFeatures: const [FontFeature.tabularFigures()],
      fontFamilyFallback: const ['JetBrains Mono', 'Roboto Mono', 'monospace'],
    );
  }

  static const TextStyle sectionTitleStyle = TextStyle(
    fontSize: 15,
    fontWeight: FontWeight.w800,
    color: obsidian,
    letterSpacing: -0.2,
  );

  static const TextStyle sectionEyebrowStyle = TextStyle(
    fontSize: 11,
    fontWeight: FontWeight.w700,
    color: textMuted,
    letterSpacing: 0.6,
  );

  /// Blends a solid accent over white to produce clean pastel badge backgrounds.
  static Color softTint(Color base, {int alpha = 22}) =>
      Color.alphaBlend(base.withAlpha(alpha), Colors.white);

  /// Clean Pure White bordered card decoration on `#F4F7FB` canvas.
  static BoxDecoration bentoCardDecoration({
    double radius = 14,
    Color borderColor = borderSubtle,
    double borderWidth = 1.0,
    Color color = cardSurface,
  }) {
    return BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(color: borderColor, width: borderWidth),
      boxShadow: const [
        BoxShadow(
          color: Color(0x0A0F172A),
          blurRadius: 10,
          offset: Offset(0, 3),
        ),
      ],
    );
  }

  /// Crisp Cobalt Hero Gradient Card (Trip Hero / Boarding Pass / Radar Banner).
  static BoxDecoration heroDarkCardDecoration({double radius = 16}) {
    return BoxDecoration(
      gradient: const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [cobalt, cobaltDeep],
      ),
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(color: cobaltDeep, width: 1.0),
      boxShadow: const [
        BoxShadow(
          color: Color(0x241E3A8A),
          blurRadius: 16,
          offset: Offset(0, 6),
        ),
      ],
    );
  }

  /// Soft Cobalt banner card decoration (Info / Tips / Pro Tips).
  static BoxDecoration softTealCardDecoration({double radius = 12}) {
    return BoxDecoration(
      color: accentTealSurface,
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(color: cobaltBorder, width: 1.0),
    );
  }

  static ThemeData get lightTheme {
    return ThemeData(
      useMaterial3: true,
      scaffoldBackgroundColor: canvasBackground,
      colorScheme: ColorScheme.fromSeed(
        seedColor: cobalt,
        primary: cobalt,
        secondary: cobaltDeep,
        surface: cardSurface,
        // Note: 'background' is deprecated in Material 3 (Flutter 3.22+).
        // ignore: deprecated_member_use
        background: canvasBackground,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.white,
        foregroundColor: obsidian,
        elevation: 0,
        scrolledUnderElevation: 0.5,
        surfaceTintColor: Colors.transparent,
        centerTitle: false,
        iconTheme: IconThemeData(color: obsidian),
        titleTextStyle: TextStyle(
          color: obsidian,
          fontSize: 17.5,
          fontWeight: FontWeight.w800,
          letterSpacing: -0.2,
        ),
      ),
      cardTheme: CardTheme(
        color: cardSurface,
        elevation: 0.5,
        shadowColor: const Color(0x0A0F172A),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: const BorderSide(color: borderSubtle),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: canvasBackground,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: borderSubtle),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: borderSubtle),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: cobalt, width: 1.8),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: cobalt,
          foregroundColor: Colors.white,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          textStyle: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}
