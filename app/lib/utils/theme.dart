import 'package:flutter/material.dart';

class AppTheme {
  // Vardayini Sweets Signature Color Palette (Exact Website Match)
  static const Color royalBlue = Color(0xFF0B1B4F);
  static const Color royalBlueLight = Color(0xFF1E3A8A);
  static const Color royalBlueSoft = Color(0xFFEEF3FF);

  static const Color saffronGold = Color(0xFFDFB755);
  static const Color goldDark = Color(0xFFB89130);
  static const Color goldSoft = Color(0xFFFBF3DB);

  static const Color canvas = Color(0xFFFDFCFA);
  static const Color surface = Colors.white;

  static const Color textMain = Color(0xFF182230);
  static const Color textMuted = Color(0xFF5E6D82);
  static const Color borderLight = Color(0x140B1B4F);

  static const Color success = Color(0xFF0A7E4B);
  static const Color error = Color(0xFFDC2626);

  static ThemeData get lightTheme {
    return ThemeData(
      useMaterial3: true,
      scaffoldBackgroundColor: canvas,
      primaryColor: royalBlue,
      colorScheme: ColorScheme.fromSeed(
        seedColor: royalBlue,
        primary: royalBlue,
        secondary: saffronGold,
        surface: surface,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: surface,
        elevation: 0,
        centerTitle: false,
        iconTheme: IconThemeData(color: royalBlue),
        titleTextStyle: TextStyle(
          color: royalBlue,
          fontSize: 20,
          fontWeight: FontWeight.bold,
          letterSpacing: 0.2,
        ),
      ),
      cardTheme: CardThemeData(
        color: surface,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: borderLight, width: 1),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: royalBlue,
          foregroundColor: Colors.white,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          textStyle: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: surface,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: borderLight),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: borderLight),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: royalBlue, width: 1.5),
        ),
      ),
    );
  }
}
