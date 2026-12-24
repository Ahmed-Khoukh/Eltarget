import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppTheme {
  // Theme Color Palette
  static const Color primaryGold = Color(0xFF735C00);
  static const Color metallicGold = Color(0xFFD4AF37);
  static const Color obsidianDark = Color(0xFF1A1A1A);
  static const Color obsidianGrey = Color(0xFF5F5E5E);
  static const Color champagneWhite = Color(0xFFFBF9F9);
  static const Color onSurfaceDark = Color(0xFF1B1C1C);
  static const Color outlineGold = Color(0xFF7F7663);
  static const Color outlineVariantGold = Color(0xFFD0C5AF);
  
  // Surfaces
  static const Color surfaceContainerLowest = Color(0xFFFFFFFF);
  static const Color surfaceContainerLow = Color(0xFFF5F3F3);
  static const Color surfaceContainer = Color(0xFFEFEDED);
  static const Color surfaceContainerHigh = Color(0xFFE9E8E7);
  static const Color surfaceContainerHighest = Color(0xFFE4E2E2);

  static ThemeData get lightTheme {
    return ThemeData(
      useMaterial3: true,
      scaffoldBackgroundColor: champagneWhite,
      colorScheme: const ColorScheme(
        brightness: Brightness.light,
        primary: primaryGold,
        onPrimary: Colors.white,
        primaryContainer: metallicGold,
        onPrimaryContainer: Color(0xFF554300),
        secondary: obsidianGrey,
        onSecondary: Colors.white,
        secondaryContainer: surfaceContainer,
        onSecondaryContainer: Color(0xFF636262),
        surface: champagneWhite,
        onSurface: onSurfaceDark,
        error: Color(0xFFBA1A1A),
        onError: Colors.white,
        errorContainer: Color(0xFFFFDAD6),
        onErrorContainer: Color(0xFF93000A),
        outline: outlineGold,
        outlineVariant: outlineVariantGold,
      ),
      textTheme: GoogleFonts.hankenGroteskTextTheme(
        ThemeData.light().textTheme.copyWith(
          displayLarge: const TextStyle(fontWeight: FontWeight.bold),
          headlineLarge: const TextStyle(fontWeight: FontWeight.bold),
          headlineMedium: const TextStyle(fontWeight: FontWeight.w600),
          headlineSmall: const TextStyle(fontWeight: FontWeight.w600),
          bodyLarge: const TextStyle(fontWeight: FontWeight.normal),
          bodyMedium: const TextStyle(fontWeight: FontWeight.normal),
          labelLarge: const TextStyle(fontWeight: FontWeight.bold, letterSpacing: 1.2),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: outlineVariantGold),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: outlineVariantGold),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: primaryGold, width: 1.5),
        ),
      ),
    );
  }

  // Monospace font style for weights & technical displays
  static TextStyle dataDisplay({
    double fontSize = 16,
    FontWeight fontWeight = FontWeight.w500,
    Color? color,
  }) {
    return GoogleFonts.jetBrainsMono(
      fontSize: fontSize,
      fontWeight: fontWeight,
      color: color,
      letterSpacing: -0.5,
    );
  }
}
