import 'package:flutter/material.dart';

class AppTheme {
  static const Color emeraldPrimary = Color(0xFF0D6E52);
  static const Color emeraldContainer = Color(0xFFCFF3E4);
  static const Color onEmeraldContainer = Color(0xFF063829);

  static const Color expenseCoral = Color(0xFFC84B31);
  static const Color expenseContainer = Color(0xFFFFDAD2);
  static const Color onExpenseContainer = Color(0xFF470D04);

  static const Color amberWarning = Color(0xFFB86B1A);
  static const Color alabasterBg = Color(0xFFF7F8F5);
  static const Color slateDarkBg = Color(0xFF0F1412);

  static const List<Color> chartPalette = [
    Color(0xFF0D6E52),
    Color(0xFFC84B31),
    Color(0xFFD9822B),
    Color(0xFF2B6CB0),
    Color(0xFF6B46C1),
    Color(0xFF008B8B),
    Color(0xFF6D7A72),
  ];

  static ThemeData light() {
    final scheme = ColorScheme.fromSeed(
      seedColor: emeraldPrimary,
      brightness: Brightness.light,
      primary: emeraldPrimary,
      primaryContainer: emeraldContainer,
      onPrimaryContainer: onEmeraldContainer,
      error: expenseCoral,
      errorContainer: expenseContainer,
      onErrorContainer: onExpenseContainer,
      surface: Colors.white,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: alabasterBg,
      cardTheme: CardThemeData(
        color: Colors.white,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: Colors.grey.shade200),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
        ),
      ),
    );
  }

  static ThemeData dark() {
    final scheme = ColorScheme.fromSeed(
      seedColor: const Color(0xFF56D4A7),
      brightness: Brightness.dark,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: slateDarkBg,
      cardTheme: CardThemeData(
        color: const Color(0xFF161D1A),
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: Color(0xFF28332E)),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: const Color(0xFF161D1A),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
        ),
      ),
    );
  }
}
