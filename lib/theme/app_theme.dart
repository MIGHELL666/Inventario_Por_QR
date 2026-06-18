import 'package:flutter/material.dart';

/// CLASE: AppTheme
/// Centraliza la definición de estilos, colores, fuentes y formas de toda la aplicación.
/// En vez de definir estilos individuales en cada pantalla (lo cual duplicaría código
/// y dificultaría cambios futuros), especificamos una paleta global dentro del widget `MaterialApp`
/// usando `ThemeData`.
class AppTheme {
  // --- PALETA DE COLORES GLOBAL (Diseño Premium) ---
  static const Color primary = Color(0xFF4F46E5);       // Color primario: Indigo moderno y llamativo
  static const Color primaryDark = Color(0xFF3730A3);   // Variante oscura del color primario
  static const Color accent = Color(0xFF10B981);        // Color de acento: Esmeralda / Menta para éxitos
  static const Color background = Color(0xFFF9FAFB);    // Fondo general: Gris casi blanco sumamente limpio
  static const Color surface = Colors.white;            // Fondos de tarjetas, diálogos y menús
  static const Color textPrimary = Color(0xFF111827);   // Color principal de texto (Gris muy oscuro para legibilidad)
  static const Color textSecondary = Color(0xFF6B7280); // Color de textos secundarios/deshabilitados (Gris medio)

  // --- COLORES DE ESTADO SEMÁNTICOS ---
  static const Color success = Color(0xFF10B981);       // Operación exitosa (Verde)
  static const Color warning = Color(0xFFF59E0B);       // Alerta intermedia (Ámbar / Amarillo para stock bajo)
  static const Color danger = Color(0xFFEF4444);        // Error / Peligro (Coral o Rojo)

  /// lightTheme:
  /// Retorna el árbol de configuración visual `ThemeData` adaptado a pantallas claras.
  static ThemeData get lightTheme {
    return ThemeData(
      // Habilita Material 3, la última especificación de diseño de Google con bordes redondeados
      // y esquemas de color dinámicos.
      useMaterial3: true,

      // Genera una paleta de colores coherente de forma automática a partir de un color semilla
      colorScheme: ColorScheme.fromSeed(
        seedColor: primary,
        primary: primary,
        secondary: accent,
        error: danger,
        surface: surface,
      ),
      
      // Color de fondo para todas las vistas con andamiaje Scaffold
      scaffoldBackgroundColor: background,

      // CONFIGURACIÓN: AppBars globales
      appBarTheme: const AppBarTheme(
        backgroundColor: surface,
        elevation: 0, // Sin sombras duras tradicionales para un look plano premium
        centerTitle: false,
        iconTheme: IconThemeData(color: textPrimary),
        titleTextStyle: TextStyle(
          color: textPrimary,
          fontSize: 20,
          fontWeight: FontWeight.bold,
          fontFamily: 'Roboto',
        ),
      ),

      // CONFIGURACIÓN: Tarjetas (Cards) globales
      cardTheme: CardThemeData(
        color: surface,
        elevation: 2, // Sombra suave difusa
        shadowColor: Colors.black.withValues(alpha: 0.04),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)), // Bordes curvos modernos
      ),

      // CONFIGURACIÓN: Botones Elevados (ElevatedButtons) globales
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: primary,
          foregroundColor: Colors.white,
          elevation: 0,
          // Tamaño mínimo crítico: la altura 52px garantiza facilidad de interacción en móviles (UX).
          // El ancho mínimo es de 88px.
          minimumSize: const Size(88, 52),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
        ),
      ),

      // CONFIGURACIÓN: Campos de entrada de Texto (Inputs / TextFields) globales
      inputDecorationTheme: InputDecorationTheme(
        filled: true, // Habilita color de fondo relleno
        fillColor: Colors.grey[50],
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        
        // Bordes por defecto (Redondeados y sutiles)
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.grey[200]!),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.grey[200]!),
        ),
        
        // Borde cuando el usuario hace clic y está editando activamente (cambia a color primario más grueso)
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: primary, width: 2),
        ),
        
        // Borde cuando la validación falla (se dibuja en color rojo de alerta)
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: danger),
        ),
        labelStyle: const TextStyle(color: textSecondary),
        floatingLabelStyle: const TextStyle(color: primary),
      ),

      // CONFIGURACIÓN: Botones flotantes (FAB)
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: primary,
        foregroundColor: Colors.white,
        elevation: 4,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
    );
  }
}
