import 'package:flutter/material.dart';

// TakoQ design tokens
// Owner: Arlyssa (Quality/Process)
class TakoQColors {
  static const Color primaryGreen = Color(0xFF2F6B4F);
  static const Color accentOrange = Color(0xFFE87524);
  static const Color scaffoldCream = Color(0xFFF7F4EF);
  static const Color surfaceWhite = Color(0xFFFFFFFF);
  static const Color bannerMint = Color(0xFFE8F5E9);
  static const Color textPrimary = Color(0xFF1A1A1A);
  static const Color textSecondary = Color(0xFF6B6B6B);
  static const Color tvBackground = Color(0xFF1A1A1A);
  static const Color tvReadyNumber = Color(0xFF81C784);
  static const Color preparing = accentOrange;
  static const Color ready = primaryGreen;
}

class TakoQRadii {
  static const double card = 16;
  static const double button = 12;
  static const double input = 12;
  static const double pill = 999;
}

ThemeData buildTakoQTheme() {
  return ThemeData(  
    useMaterial3: true,
    colorScheme: ColorScheme.fromSeed(  
      seedColor: TakoQColors.primaryGreen,
      primary: TakoQColors.primaryGreen,
      secondary: TakoQColors.accentOrange,
      surface: TakoQColors.scaffoldCream,
    ),
    scaffoldBackgroundColor: TakoQColors.scaffoldCream,
  );
}