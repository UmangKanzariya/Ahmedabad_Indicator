import 'package:flutter/material.dart';

/// Unified Option C ("Obsidian Ink & Mobility Emerald-Teal") Design System.
/// Single source of truth for colors, typography, surfaces, and card decorations across all screens.
class AppTheme {
  AppTheme._();

  // Option C Core Palette
  static const Color canvasBackground = Color(0xFFF6F8FA); // Crisp Snow Mist
  static const Color cardSurface = Colors.white;
  static const Color cloudSurface = Color(0xFFEDF1F5); // Soft Cloud Pills & Inputs
  static const Color borderSubtle = Color(0xFFE2E8F0);

  // Brand & Contrast Colors
  static const Color obsidian = Color(0xFF0F172A); // Deep Obsidian Primary Buttons / Hero
  static const Color obsidianLight = Color(0xFF1E293B);
  static const Color textPrimary = Color(0xFF0F172A);
  static const Color textSecondary = Color(0xFF64748B);
  static const Color textMuted = Color(0xFF94A3B8);

  // Mobility Emerald-Teal Accent System
  static const Color accentTeal = Color(0xFF0D9488);
  static const Color accentTealLight = Color(0xFF14B8A6);
  static const Color accentTealDark = Color(0xFF0F766E);
  static const Color accentTealSurface = Color(0xFFF0FDFA);
  static const Color accentTealBorder = Color(0xFF99F6E4);
  static const Color accentTealPill = Color(0xFFCCFBF1);

  // Legacy aliases kept mapped cleanly
  static const Color primaryNavy = obsidian;
  static const Color primaryRoyal = obsidianLight;
  static const Color accentSaffron = accentTeal;
  static const Color lightBackground = canvasBackground;

  // Transit Stepper & Semantic Colors
  static const Color originGreen = Color(0xFF10B981);
  static const Color destRed = Color(0xFFEF4444);
  static const Color emeraldSuccessBg = Color(0xFFECFDF5);
  static const Color emeraldSuccessBorder = Color(0xFFA7F3D0);
  static const Color emeraldSuccessText = Color(0xFF047857);

  // Official Transit Mode Colors
  static const Color metroColor = Color(0xFF0284C7); // Sky 600
  static const Color brtsColor = Color(0xFFDC2626); // Red 600
  static const Color amtsColor = Color(0xFF16A34A); // Green 600

  /// Blends a solid accent over white to produce clean pastel badge backgrounds.
  static Color softTint(Color base, {int alpha = 24}) =>
      Color.alphaBlend(base.withAlpha(alpha), Colors.white);

  /// Standard white card decoration used across cards & containers.
  static BoxDecoration bentoCardDecoration({
    double radius = 18,
    Color borderColor = borderSubtle,
    double borderWidth = 1.0,
  }) {
    return BoxDecoration(
      color: cardSurface,
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(color: borderColor, width: borderWidth),
      boxShadow: const [
        BoxShadow(
          color: Color(0x0A0F172A),
          blurRadius: 12,
          offset: Offset(0, 4),
        ),
      ],
    );
  }

  /// Dark Obsidian Hero Card decoration (Boarding Pass / Radar Banner / Line Stats).
  static BoxDecoration heroDarkCardDecoration({double radius = 20}) {
    return BoxDecoration(
      gradient: const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [obsidian, obsidianLight],
      ),
      borderRadius: BorderRadius.circular(radius),
      boxShadow: const [
        BoxShadow(
          color: Color(0x240F172A),
          blurRadius: 16,
          offset: Offset(0, 6),
        ),
      ],
    );
  }

  /// Soft Mint-Teal banner card decoration (Pro-Tip / Live Service / NCMC Tip).
  static BoxDecoration softTealCardDecoration({double radius = 16}) {
    return BoxDecoration(
      gradient: const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [accentTealSurface, Color(0xFFECFDF5)],
      ),
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(color: accentTealBorder, width: 1.2),
    );
  }

  static ThemeData get lightTheme {
    return ThemeData(
      useMaterial3: true,
      scaffoldBackgroundColor: canvasBackground,
      colorScheme: ColorScheme.fromSeed(
        seedColor: accentTeal,
        primary: obsidian,
        secondary: accentTeal,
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
          fontSize: 18,
          fontWeight: FontWeight.w800,
          letterSpacing: 0.2,
        ),
      ),
      cardTheme: CardTheme(
        color: cardSurface,
        elevation: 1.0,
        shadowColor: const Color(0x0A0F172A),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: borderSubtle),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: cloudSurface,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: accentTeal, width: 1.8),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: obsidian,
          foregroundColor: Colors.white,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),
          textStyle: const TextStyle(
            fontSize: 14.5,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
    );
  }
}
