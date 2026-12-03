import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppTheme {
  // ── Core Palette ──────────────────────────────────────────────────────────
  static const Color navy = Color(0xFF0D1830);
  static const Color navyMid = Color(0xFF152236);
  static const Color navyLight = Color(0xFF1E3048);
  static const Color navySurface = Color(0xFF223860);

  static const Color gold = Color(0xFFE8A030);
  static const Color goldLight = Color(0xFFF5C870);
  static const Color goldPale = Color(0xFFD4993A);
  static const Color amber = Color(0xFFC97820);
  static const Color champagne = Color(0xFFE8C98A);

  static const Color blueAccent = Color(0xFF4AADE8);
  static const Color blueLight = Color(0xFF6FC2F0);

  static const Color white = Color(0xFFFFFFFF);
  static const Color whiteDim = Color(0x8CFFFFFF);
  static const Color whiteFaint = Color(0x26FFFFFF);

  static const Color successGreen = Color(0xFF2A9D6A);
  static const Color errorRed = Color(0xFFB03A2E);
  static const Color warningAmber = Color(0xFFD4993A);

  static const Color darkText = Color(0xFFEAE0D0);
  static const Color midText = Color(0xFF8A9BB0);
  static const Color shadowColor = Color(0x40000000);

  // ── Legacy aliases (do not remove — used across existing screens) ─────────
  static const Color lightBg = navyMid;
  static const Color skyBlue = blueAccent;
  static const Color deepSky = blueAccent;
  static const Color sunOrange = gold;
  static const Color cloudWhite = white;
  static const Color tomatoRed = errorRed;
  static const Color cheeseYellow = warningAmber;
  static const Color leafGreen = successGreen;
  static const Color softPurple = Color(0xFFB69CF1);
  static const Color cardWhite = navySurface;

  // ── Glass ─────────────────────────────────────────────────────────────────
  static const Color glassSurface = Color(0x0FFFFFFF);
  static const Color glassBorder = Color(0x40E8A030);
  static const Color glassBorderBlue = Color(0x404AADE8);

  // ── Gradients ─────────────────────────────────────────────────────────────

  static const LinearGradient worldGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [
      Color(0xFF180800),
      Color(0xFF2A1000),
      Color(0xFF3D1A00),
      Color(0xFF1A0D00),
      Color(0xFF07101C),
      Color(0xFF040C16),
    ],
    stops: [0.0, 0.25, 0.45, 0.55, 0.75, 1.0],
  );

  static const LinearGradient upperWorldGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [
      Color(0xFF1C0800),
      Color(0xFF2E1200),
      Color(0xFF3D1A00),
    ],
  );

  static const LinearGradient lowerWorldGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [
      Color(0xFF060F1C),
      Color(0xFF0A1828),
      Color(0xFF040C16),
    ],
  );

  static const LinearGradient goldGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      Color(0xFFF5C870),
      Color(0xFFE8A030),
      Color(0xFFC97820),
    ],
  );

  static const LinearGradient goldDimGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      Color(0x40F5C870),
      Color(0x40E8A030),
    ],
  );

  static const LinearGradient successGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF2A9D6A), Color(0xFF1E7A52)],
  );

  // Legacy alias kept for existing screens that reference skyGradient
  static const LinearGradient skyGradient = lowerWorldGradient;

  // ── Typography ────────────────────────────────────────────────────────────

  static TextStyle get displayStyle => GoogleFonts.cormorantGaramond(
        fontSize: 48,
        fontWeight: FontWeight.w600,
        color: gold,
        letterSpacing: 4.0,
        height: 1.1,
      );

  static TextStyle get headingStyle => GoogleFonts.cormorantGaramond(
        fontSize: 32,
        fontWeight: FontWeight.w600,
        color: white,
        letterSpacing: 1.0,
        height: 1.2,
      );

  static TextStyle get subheadingStyle => GoogleFonts.cormorantGaramond(
        fontSize: 22,
        fontWeight: FontWeight.w500,
        color: white,
        letterSpacing: 0.5,
        height: 1.3,
      );

  static TextStyle get bodyStyle => GoogleFonts.jost(
        fontSize: 14,
        fontWeight: FontWeight.w300,
        color: whiteDim,
        height: 1.65,
        letterSpacing: 0.2,
      );

  static TextStyle get labelStyle => GoogleFonts.jost(
        fontSize: 10,
        fontWeight: FontWeight.w400,
        color: champagne,
        letterSpacing: 3.5,
        height: 1.4,
      );

  static TextStyle get captionStyle => GoogleFonts.jost(
        fontSize: 11,
        fontWeight: FontWeight.w300,
        color: midText,
        letterSpacing: 0.3,
        height: 1.5,
      );

  static TextStyle get buttonStyle => GoogleFonts.jost(
        fontSize: 11,
        fontWeight: FontWeight.w500,
        letterSpacing: 2.5,
        color: navy,
      );

  static TextStyle get buttonOutlineStyle => GoogleFonts.jost(
        fontSize: 11,
        fontWeight: FontWeight.w500,
        letterSpacing: 2.5,
        color: gold,
      );

  // ── ThemeData ─────────────────────────────────────────────────────────────
  static ThemeData get dark {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      scaffoldBackgroundColor: navy,
      colorScheme: const ColorScheme.dark(
        primary: gold,
        secondary: blueAccent,
        surface: navyMid,
        error: errorRed,
      ),
      textTheme: GoogleFonts.jostTextTheme(ThemeData.dark().textTheme).copyWith(
        displayLarge: displayStyle,
        headlineMedium: headingStyle,
        titleMedium: subheadingStyle,
        bodyMedium: bodyStyle,
        labelLarge: labelStyle,
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        titleTextStyle: GoogleFonts.cormorantGaramond(
          fontSize: 22,
          fontWeight: FontWeight.w600,
          color: gold,
          letterSpacing: 2.0,
        ),
        iconTheme: const IconThemeData(color: gold),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: gold,
          foregroundColor: navy,
          minimumSize: const Size(double.infinity, 54),
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(50)),
          elevation: 0,
          textStyle: buttonStyle,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: gold,
          side: const BorderSide(color: gold, width: 1),
          minimumSize: const Size(double.infinity, 54),
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(50)),
          textStyle: buttonOutlineStyle,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: glassSurface,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: glassBorder, width: 1),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: glassBorder, width: 1),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: gold, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: errorRed, width: 1),
        ),
        labelStyle: GoogleFonts.jost(
            color: midText, fontSize: 13, fontWeight: FontWeight.w300),
        hintStyle: GoogleFonts.jost(
            color: midText, fontSize: 13, fontWeight: FontWeight.w300),
        prefixIconColor: midText,
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: navyLight,
        contentTextStyle: GoogleFonts.jost(color: white, fontSize: 13),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        behavior: SnackBarBehavior.floating,
      ),
      dividerTheme: const DividerThemeData(
        color: glassBorder,
        thickness: 0.5,
      ),
    );
  }

  // ── Box Decorations ───────────────────────────────────────────────────────

  /// Frosted glass card — neutral static
  static BoxDecoration glassCard({
    double radius = 24,
    Color borderColor = glassBorder,
    Color surfaceColor = glassSurface,
  }) =>
      BoxDecoration(
        color: surfaceColor,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: borderColor, width: 1),
        boxShadow: const [
          BoxShadow(
            color: Color(0x26000000),
            blurRadius: 24,
            offset: Offset(0, 8),
          ),
        ],
      );

  /// Gold-accented glass card — for active/selected states
  static BoxDecoration glassCardGold({double radius = 24}) => BoxDecoration(
        color: const Color(0x1AE8A030),
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: gold, width: 1),
        boxShadow: [
          BoxShadow(
            color: gold.withValues(alpha: 0.18),
            blurRadius: 32,
            offset: const Offset(0, 8),
          ),
        ],
      );

  /// Blue-accented glass card — for Gorash / requester states
  static BoxDecoration glassCardBlue({double radius = 24}) => BoxDecoration(
        color: const Color(0x1A4AADE8),
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: blueAccent, width: 1),
        boxShadow: [
          BoxShadow(
            color: blueAccent.withValues(alpha: 0.15),
            blurRadius: 32,
            offset: const Offset(0, 8),
          ),
        ],
      );

  // ── Legacy card aliases (used by loyalty_screen, invoice_screen, widgets) ─
  /// Alias: plain glass card — replaces old white card
  static BoxDecoration whiteCard({double radius = 24}) =>
      glassCard(radius: radius);

  /// Alias: gold glass card — replaces old sky card
  static BoxDecoration get skyCard => glassCardGold();

  /// Alias: green glass card — replaces old green card
  static BoxDecoration get greenCard => glassCard(
        borderColor: successGreen,
        surfaceColor: const Color(0x0A2A9D6A),
      );

  /// Horizon glow line
  static BoxDecoration get horizonLine => const BoxDecoration(
        gradient: LinearGradient(
          colors: [
            Colors.transparent,
            Color(0x66E8A030),
            Color(0xBFFFDC78),
            Color(0x66E8A030),
            Colors.transparent,
          ],
          stops: [0.0, 0.2, 0.5, 0.8, 1.0],
        ),
        boxShadow: [
          BoxShadow(
            color: Color(0x59E8A030),
            blurRadius: 28,
            spreadRadius: 2,
          ),
        ],
      );

  // ── Shared Dimensions ─────────────────────────────────────────────────────
  static const double defaultPadding = 20.0;
  static const double cardRadius = 24.0;
  static const double pillRadius = 50.0;
  static const double buttonHeight = 54.0;
}
