import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'app_colors.dart';
abstract final class AppTheme {
  static ThemeData get dark {
    final base = ThemeData(
      brightness: Brightness.dark,
      scaffoldBackgroundColor: AppColors.background,
      colorScheme: const ColorScheme.dark(primary: AppColors.brand, surface: AppColors.surface),
      appBarTheme: const AppBarTheme(backgroundColor: Colors.transparent, elevation: 0),
    );
    return base.copyWith(
      textTheme: GoogleFonts.interTextTheme(base.textTheme).copyWith(
        displayLarge: GoogleFonts.bricolageGrotesque(fontWeight: FontWeight.w800, color: AppColors.textPrimary),
        headlineLarge: GoogleFonts.bricolageGrotesque(fontWeight: FontWeight.w800, color: AppColors.textPrimary),
        headlineMedium: GoogleFonts.bricolageGrotesque(fontWeight: FontWeight.w700, color: AppColors.textPrimary),
        titleLarge: GoogleFonts.bricolageGrotesque(fontWeight: FontWeight.w700, color: AppColors.textPrimary),
      ),
    );
  }
}
