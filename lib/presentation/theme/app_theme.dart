import 'package:flutter/material.dart';

/// Central theme for NetPulse.
/// Dark theme chosen: easier to read status colors on darker backgrounds.
class AppTheme {
  AppTheme._();

  static const Color _primary = Color(0xFF1E88E5);   // blue
  static const Color _surface = Color(0xFF1E1E2C);
  static const Color _background = Color(0xFF12121C);

  static const Color colorAlive = Color(0xFF4CAF50);       // green
  static const Color colorHighLatency = Color(0xFFFFB300);  // amber
  static const Color colorUnreachable = Color(0xFFEF5350);  // red

  static ThemeData get dark => ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        colorScheme: ColorScheme.dark(
          primary: _primary,
          surface: _surface,
          onPrimary: Colors.white,
          onSurface: Colors.white,
        ),
        scaffoldBackgroundColor: _background,
        cardTheme: CardThemeData(
          color: _surface,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: _background,
          elevation: 0,
          centerTitle: false,
          titleTextStyle: TextStyle(
            color: Colors.white,
            fontSize: 20,
            fontWeight: FontWeight.w600,
          ),
        ),
        floatingActionButtonTheme: const FloatingActionButtonThemeData(
          backgroundColor: _primary,
          foregroundColor: Colors.white,
        ),
      );
}
