import 'package:flutter/material.dart';

class AppColors {
  static const Color primary = Color(0xFF0A2342);
  static const Color secondary = Color(0xFF2CA58D);
  static const Color background = Color(0xFFF4F7F5);
  static const Color accent = Color(0xFFE8A020);
  static const Color error = Color(0xFFE53935);
  static const Color white = Colors.white;
}

class AppTheme {
  static ThemeData get lightTheme {
    return ThemeData(
      useMaterial3: true,
      fontFamily: 'OpenSans',

      colorScheme: ColorScheme.fromSeed(
        seedColor: AppColors.primary,
        primary: AppColors.primary,
        secondary: AppColors.secondary,
        tertiary: AppColors.accent,
        surface: AppColors.background,
        error: AppColors.error,
      ),

      scaffoldBackgroundColor: AppColors.background,

      // --- CONFIGURACIÓN DE TEXTOS (FIGMA) ---
      textTheme: const TextTheme(
        // "Inicie Sesión" / "Regístrate"
        displayLarge: TextStyle(
          fontSize: 32,
          fontFamily: 'Montserrat',
          fontWeight: FontWeight.w700,
          color: AppColors.primary,
          letterSpacing: -0.5,
        ),
        // Estilo para precios destacados (Dorado)
        displayMedium: TextStyle(
          fontSize: 20,
          fontWeight: FontWeight.bold,
          color: AppColors.accent,
        ),
        // Texto de los botones
        labelLarge: TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.w600,
          color: AppColors.white,
        ),
        // Texto general de la app
        bodyMedium: TextStyle(
          fontSize: 14,
          color: Colors.black87,
        ),
        // Mensajes de error pequeños
        bodySmall: TextStyle(
          fontSize: 12,
          color: AppColors.error,
        ),
      ),

      // --- CONFIGURACIÓN DE INPUTS (FIGMA) ---
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.white,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        hintStyle: const TextStyle(color: Colors.grey, fontSize: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: Colors.grey.shade300),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: AppColors.secondary, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: AppColors.error),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: AppColors.error, width: 1.5),
        ),
      ),
    );
  }
}