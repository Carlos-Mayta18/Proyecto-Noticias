import 'package:flutter/material.dart';

import '../widgets/peru_brand_widgets.dart';

class AppTheme {
  AppTheme._();

  static const Color _cardLight = Color(0xFFFFFFFF);
  static const Color _surfaceDark = Color(0xFF12100F);
  static const Color _cardDark = Color(0xFF1C1918);

  static ThemeData get light {
    final colorScheme = ColorScheme.fromSeed(
      seedColor: PeruColors.crimson,
      primary: PeruColors.crimson,
      secondary: PeruColors.intiGold,
      brightness: Brightness.light,
      surface: PeruColors.warmPaper,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: PeruColors.warmPaper,
      appBarTheme: const AppBarTheme(
        backgroundColor: _cardLight,
        foregroundColor: PeruColors.warmInk,
        elevation: 0,
        scrolledUnderElevation: 1.5,
        surfaceTintColor: Colors.transparent,
        centerTitle: false,
      ),
      cardTheme: CardThemeData(
        color: _cardLight,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: PeruColors.warmBorder),
        ),
      ),
      chipTheme: ChipThemeData(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
        ),
      ),
    );
  }

  static ThemeData get dark {
    final colorScheme = ColorScheme.fromSeed(
      seedColor: PeruColors.crimson,
      primary: const Color(0xFFE5485D),
      secondary: const Color(0xFFE8A04C),
      brightness: Brightness.dark,
      surface: _surfaceDark,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: _surfaceDark,
      appBarTheme: const AppBarTheme(
        backgroundColor: _cardDark,
        foregroundColor: Color(0xFFFBF8F5),
        elevation: 0,
        scrolledUnderElevation: 1.5,
        surfaceTintColor: Colors.transparent,
        centerTitle: false,
      ),
      cardTheme: CardThemeData(
        color: _cardDark,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: Color(0xFF2D2725)),
        ),
      ),
      chipTheme: ChipThemeData(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
        ),
      ),
    );
  }
}
