import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class CyferxTheme {
  // Core Color Palette — Dark Cyber
  static const Color bgDeep = Color(0xFF050A14);
  static const Color bgCard = Color(0xFF0A1628);
  static const Color bgSurface = Color(0xFF0F1F3D);
  static const Color bgGlass = Color(0x1A1E4080);

  static const Color accentCyan = Color(0xFF00FFE5);
  static const Color accentBlue = Color(0xFF0D84FF);
  static const Color accentPurple = Color(0xFF7C3AED);
  static const Color accentNeon = Color(0xFF39FF14);

  static const Color threatCritical = Color(0xFFFF2D55);
  static const Color threatHigh = Color(0xFFFF6B35);
  static const Color threatMedium = Color(0xFFFFCC00);
  static const Color threatLow = Color(0xFF34C759);
  static const Color threatInfo = Color(0xFF00B4FF);

  static const Color textPrimary = Color(0xFFE8F4FF);
  static const Color textSecondary = Color(0xFF7A9CC0);
  static const Color textMuted = Color(0xFF3A5070);

  static const Color borderGlow = Color(0x3300FFE5);
  static const Color borderSubtle = Color(0x1A4080FF);

  // Gradients
  static const LinearGradient cardGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF0A1628), Color(0xFF071020)],
  );

  static const LinearGradient criticalGradient = LinearGradient(
    colors: [Color(0x33FF2D55), Color(0x11FF2D55)],
  );

  static const LinearGradient cyanGradient = LinearGradient(
    colors: [Color(0xFF00FFE5), Color(0xFF0D84FF)],
  );

  static ThemeData get darkTheme {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      scaffoldBackgroundColor: bgDeep,
      colorScheme: const ColorScheme.dark(
        primary: accentCyan,
        secondary: accentBlue,
        surface: bgCard,
        background: bgDeep,
        error: threatCritical,
      ),
      textTheme: GoogleFonts.spaceGroteskTextTheme(
        const TextTheme(
          displayLarge: TextStyle(color: textPrimary),
          displayMedium: TextStyle(color: textPrimary),
          bodyLarge: TextStyle(color: textSecondary),
          bodyMedium: TextStyle(color: textSecondary),
        ),
      ),
      cardTheme: CardThemeData(
        color: bgCard,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: borderSubtle, width: 1),
        ),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: bgDeep,
        elevation: 0,
        titleTextStyle: GoogleFonts.orbitron(
          color: textPrimary,
          fontSize: 18,
          fontWeight: FontWeight.w600,
          letterSpacing: 2,
        ),
        iconTheme: const IconThemeData(color: accentCyan),
      ),
      dividerColor: borderSubtle,
    );
  }
}
