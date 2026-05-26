import 'package:flutter/material.dart';

class AppTheme {
  // Paleta de Cores
  static const Color douradoPremium = Color(0xFFD4AF37);
  static const Color superficesClaras = Color(0xFFF9F9FF);
  static const Color cinzaCarvao = Color(0xFF2F2F2F);
  static const Color azulMarinhoProfundo = Color(0xFF0F172A);
  
  // Cores de Apoio / Status
  static const Color brancoPuro = Color(0xFFFFFFFF);
  static const Color cinzaBorda = Color(0xFFE2E8F0);
  static const Color cinzaSubtitulo = Color(0xFF64748B);
  
  static const Color sucessoPago = Color(0xFF10B981); // Emerald
  static const Color alertaPendente = Color(0xFFF59E0B); // Amber
  static const Color pixColor = Color(0xFF32BCAD); // Pix Teal
  static const Color dinheiroColor = Color(0xFF22C55E); // Green
  static const Color cartaoColor = Color(0xFF3B82F6); // Blue

  // Cantos arredondados padrão
  static const double borderRadiusValue = 8.0;
  static final BorderRadius borderRadius = BorderRadius.circular(borderRadiusValue);

  // Sombras ultra sutis
  static final List<BoxShadow> suaveShadow = [
    BoxShadow(
      color: Colors.black.withOpacity(0.04),
      blurRadius: 6,
      offset: const Offset(0, 2),
    ),
  ];

  static ThemeData get lightTheme {
    return ThemeData(
      useMaterial3: true,
      scaffoldBackgroundColor: superficesClaras,
      primaryColor: douradoPremium,
      colorScheme: ColorScheme.light(
        primary: douradoPremium,
        onPrimary: azulMarinhoProfundo,
        secondary: azulMarinhoProfundo,
        onSecondary: brancoPuro,
        surface: brancoPuro,
        onSurface: cinzaCarvao,
        background: superficesClaras,
        error: Colors.redAccent,
      ),
      
      // Tipografia Geométrica
      textTheme: const TextTheme(
        displayLarge: TextStyle(
          fontFamily: 'sans-serif',
          fontSize: 32,
          fontWeight: FontWeight.bold,
          color: azulMarinhoProfundo,
          letterSpacing: -0.5,
        ),
        headlineLarge: TextStyle(
          fontFamily: 'sans-serif',
          fontSize: 24,
          fontWeight: FontWeight.bold,
          color: azulMarinhoProfundo,
          letterSpacing: -0.5,
        ),
        headlineMedium: TextStyle(
          fontFamily: 'sans-serif',
          fontSize: 20,
          fontWeight: FontWeight.bold,
          color: azulMarinhoProfundo,
          letterSpacing: -0.3,
        ),
        titleLarge: TextStyle(
          fontFamily: 'sans-serif',
          fontSize: 18,
          fontWeight: FontWeight.bold,
          color: azulMarinhoProfundo,
          letterSpacing: -0.2,
        ),
        titleMedium: TextStyle(
          fontFamily: 'sans-serif',
          fontSize: 16,
          fontWeight: FontWeight.w600,
          color: cinzaCarvao,
        ),
        bodyLarge: TextStyle(
          fontFamily: 'sans-serif',
          fontSize: 16,
          fontWeight: FontWeight.normal,
          color: cinzaCarvao,
        ),
        bodyMedium: TextStyle(
          fontFamily: 'sans-serif',
          fontSize: 14,
          fontWeight: FontWeight.normal,
          color: cinzaCarvao,
        ),
        labelLarge: TextStyle(
          fontFamily: 'sans-serif',
          fontSize: 14,
          fontWeight: FontWeight.w600,
          color: azulMarinhoProfundo,
        ),
      ),

      // Input Decoration (Campos de formulário elegantes)
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: brancoPuro,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: borderRadius,
          borderSide: const BorderSide(color: cinzaBorda, width: 1),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: borderRadius,
          borderSide: const BorderSide(color: cinzaBorda, width: 1),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: borderRadius,
          borderSide: const BorderSide(color: douradoPremium, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: borderRadius,
          borderSide: const BorderSide(color: Colors.redAccent, width: 1),
        ),
        labelStyle: const TextStyle(color: cinzaSubtitulo, fontSize: 14),
        hintStyle: const TextStyle(color: cinzaSubtitulo, fontSize: 14),
      ),

      // Estilo de botões
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: douradoPremium,
          foregroundColor: azulMarinhoProfundo,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
          shape: RoundedRectangleBorder(borderRadius: borderRadius),
          textStyle: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.bold,
            letterSpacing: 0.2,
          ),
        ),
      ),
      
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: azulMarinhoProfundo,
          side: const BorderSide(color: cinzaBorda, width: 1),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
          shape: RoundedRectangleBorder(borderRadius: borderRadius),
          textStyle: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),

      // AppBar
      appBarTheme: const AppBarTheme(
        backgroundColor: superficesClaras,
        foregroundColor: azulMarinhoProfundo,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          fontFamily: 'sans-serif',
          fontSize: 20,
          fontWeight: FontWeight.bold,
          color: azulMarinhoProfundo,
        ),
      ),

      // Card
      cardTheme: CardThemeData(
        color: brancoPuro,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: borderRadius,
          side: const BorderSide(color: cinzaBorda, width: 0.8),
        ),
        margin: EdgeInsets.zero,
      ),

      // Floating Action Button
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: douradoPremium,
        foregroundColor: azulMarinhoProfundo,
        elevation: 2,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
    );
  }
}
