import 'package:flutter/material.dart';

class AppColors {
  static const Color primary      = Color(0xFF6C63FF);
  static const Color primaryDark  = Color(0xFF4A42D6);
  static const Color secondary    = Color(0xFFFF6584);
  static const Color accent       = Color(0xFF43E97B);
  static const Color accentOrange = Color(0xFFF7971E);

  // Dark
  static const Color bgDark      = Color(0xFF0F0E17);
  static const Color surface     = Color(0xFF1A1926);
  static const Color surface2    = Color(0xFF232136);
  static const Color surface3    = Color(0xFF2E2B47);
  static const Color textDim     = Color(0xFF6B6880);
  static const Color textMuted   = Color(0xFFA7A5C0);

  // Light
  static const Color bgLight     = Color(0xFFF8F7FF);
  static const Color surfaceLight= Color(0xFFFFFFFF);
}

class AppTheme {
  static ThemeData get darkTheme => _buildTheme(Brightness.dark);
  static ThemeData get lightTheme => _buildTheme(Brightness.light);

  static ThemeData _buildTheme(Brightness brightness) {
    final bool isDark = brightness == Brightness.dark;
    
    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      scaffoldBackgroundColor: isDark ? AppColors.bgDark : AppColors.bgLight,
      fontFamily: 'PlusJakartaSans',
      
      colorScheme: ColorScheme.fromSeed(
        seedColor: AppColors.primary,
        brightness: brightness,
        primary: AppColors.primary,
        secondary: AppColors.secondary,
        surface: isDark ? AppColors.surface : AppColors.surfaceLight,
        background: isDark ? AppColors.bgDark : AppColors.bgLight,
      ),

      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          color: isDark ? Colors.white : Colors.black87,
          fontSize: 18, 
          fontWeight: FontWeight.w700,
          fontFamily: 'PlusJakartaSans',
        ),
        iconTheme: IconThemeData(color: isDark ? Colors.white : Colors.black87),
      ),

      cardTheme: CardThemeData(
        color: isDark ? AppColors.surface : AppColors.surfaceLight,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: isDark ? AppColors.surface3 : Colors.black.withOpacity(0.05)),
        ),
      ),

      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primary,
          foregroundColor: Colors.white,
          elevation: 0,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          padding: const EdgeInsets.symmetric(vertical: 16),
          textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
        ),
      ),

      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: isDark ? AppColors.surface : Colors.white,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: isDark ? AppColors.surface3 : Colors.black.withOpacity(0.1)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: isDark ? AppColors.surface3 : Colors.black.withOpacity(0.1)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.primary, width: 1.5),
        ),
        labelStyle: TextStyle(color: isDark ? AppColors.textMuted : Colors.black54),
        hintStyle: TextStyle(color: isDark ? AppColors.textDim : Colors.black38),
      ),

      bottomNavigationBarTheme: BottomNavigationBarThemeData(
        backgroundColor: isDark ? AppColors.surface : AppColors.surfaceLight,
        selectedItemColor: AppColors.primary,
        unselectedItemColor: AppColors.textDim,
        type: BottomNavigationBarType.fixed,
        elevation: 0,
      ),

      textTheme: TextTheme(
        headlineMedium: TextStyle(color: isDark ? Colors.white : Colors.black87, fontWeight: FontWeight.w900),
        bodyLarge: TextStyle(color: isDark ? Colors.white : Colors.black87),
        bodyMedium: TextStyle(color: isDark ? AppColors.textMuted : Colors.black54),
        labelLarge: TextStyle(color: isDark ? AppColors.textDim : Colors.black45),
      ),
    );
  }
}
