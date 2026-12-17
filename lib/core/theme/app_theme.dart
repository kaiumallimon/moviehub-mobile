import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'app_colors.dart';
abstract final class AppTheme {
  static ThemeData get dark {
    final inter = GoogleFonts.inter().fontFamily;
    final bricolage = GoogleFonts.bricolageGrotesque().fontFamily;
    return ThemeData(
      brightness: Brightness.dark,
      scaffoldBackgroundColor: AppColors.background,
      colorScheme: const ColorScheme.dark(primary: AppColors.brand, surface: AppColors.surface),
      fontFamily: inter,
      appBarTheme: const AppBarTheme(backgroundColor: Colors.transparent, elevation: 0),
      textTheme: TextTheme(
        displayLarge: TextStyle(fontFamily: bricolage, fontWeight: FontWeight.w800, color: AppColors.textPrimary),
        headlineLarge: TextStyle(fontFamily: bricolage, fontWeight: FontWeight.w800, color: AppColors.textPrimary),
        headlineMedium: TextStyle(fontFamily: bricolage, fontWeight: FontWeight.w700, color: AppColors.textPrimary),
        titleLarge: TextStyle(fontFamily: bricolage, fontWeight: FontWeight.w700, color: AppColors.textPrimary),
      ),
    );
  }
}
