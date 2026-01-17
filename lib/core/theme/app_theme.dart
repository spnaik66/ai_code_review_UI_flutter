import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppTheme {
  // Colors based on the provided Cyberpunk reference image
  static const Color neonGreen = Color(0xFF39FF14); // High-vis Neon Green
  static const Color neonBlue = Color(0xFF00F0FF); // Cyber Cyan
  static const Color darkBackground = Color(0xFF050505); // Deep Black
  static const Color cardBackground = Color(0xFF141414); // Slightly lighter black
  static const Color textWhite = Color(0xFFEEEEEE);
  static const Color cyberPink = Color(0xFFFF0055); // Accent for errors/high risk

  static ThemeData get lightTheme {
    // We only really care about dark theme for Cyberpunk, but defining this for safety
    return darkTheme;
  }

  static ThemeData get darkTheme {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      primaryColor: neonGreen,
      scaffoldBackgroundColor: darkBackground,
      colorScheme: const ColorScheme.dark(
        primary: neonGreen,
        secondary: cyberPink,
        surface: cardBackground,
        onSurface: textWhite,
      ),
      
      // Typography - Matching the sharp, geometric look of the image
      // Using Rajdhani for that technical HUD feel
      textTheme: TextTheme(
        displayLarge: GoogleFonts.orbitron(
          fontSize: 32,
          fontWeight: FontWeight.bold,
          color: neonGreen,
          letterSpacing: 1.5,
        ),
        displayMedium: GoogleFonts.rajdhani(
          fontSize: 28,
          fontWeight: FontWeight.w700,
          color: textWhite,
        ),
        displaySmall: GoogleFonts.rajdhani(
          fontSize: 24,
          fontWeight: FontWeight.w600,
          color: neonGreen,
        ),
        headlineMedium: GoogleFonts.rajdhani(
          fontSize: 20,
          fontWeight: FontWeight.bold,
          color: textWhite,
          letterSpacing: 1.0,
        ),
        bodyLarge: GoogleFonts.rajdhani(
          fontSize: 18,
          fontWeight: FontWeight.w500,
          color: textWhite,
        ),
        bodyMedium: GoogleFonts.rajdhani(
          fontSize: 16,
          fontWeight: FontWeight.w400,
          color: textWhite.withValues(alpha: 0.8),
        ),
        labelLarge: GoogleFonts.orbitron(
          fontSize: 14,
          fontWeight: FontWeight.bold,
          color: neonGreen,
        ),
      ),
      
      // Card Theme
      cardTheme: CardThemeData(
        color: cardBackground.withValues(alpha: 0.8),
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.zero, // Sharp corners like the UI
          side: const BorderSide(color: neonGreen, width: 0.5),
        ),
      ),

      // Input Decoration
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: cardBackground,
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.zero,
          borderSide: BorderSide(color: neonGreen.withValues(alpha: 0.3)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.zero,
          borderSide: const BorderSide(color: neonGreen),
        ),
        hintStyle: GoogleFonts.rajdhani(color: Colors.white30),
        labelStyle: GoogleFonts.rajdhani(color: neonGreen),
      ),
      
      // Icon Theme
      iconTheme: const IconThemeData(
        color: neonGreen,
      ),
    );
  }
}
