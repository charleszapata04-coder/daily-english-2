import 'package:flutter/material.dart';

/// Paleta centralizada de la app. Un solo lugar para ajustar el acento
/// verde, los fondos y los estados (correcto / error / advertencia).
class AppColors {
  AppColors._();

  // Acento principal (verde), usado en botones, progreso y elementos activos.
  static const Color primary = Color(0xFF1B8A5A);
  static const Color primaryDark = Color(0xFF14704A);
  static const Color primaryLight = Color(0xFFDDF2E6);

  // Modo claro (predeterminado).
  static const Color lightBackground = Color(0xFFFAFAF8);
  static const Color lightSurface = Color(0xFFFFFFFF);
  static const Color lightSurfaceAlt = Color(0xFFF2F3F1);
  static const Color lightTextPrimary = Color(0xFF1C1E1C);
  static const Color lightTextSecondary = Color(0xFF61675F);
  static const Color lightBorder = Color(0xFFE4E6E1);

  // Modo oscuro.
  static const Color darkBackground = Color(0xFF12140F);
  static const Color darkSurface = Color(0xFF1C1F18);
  static const Color darkSurfaceAlt = Color(0xFF262A22);
  static const Color darkTextPrimary = Color(0xFFF2F4EE);
  static const Color darkTextSecondary = Color(0xFFA7ADA0);
  static const Color darkBorder = Color(0xFF32362C);

  // Estados semánticos (iguales en ambos temas para consistencia).
  static const Color success = Color(0xFF1B8A5A);
  static const Color error = Color(0xFFD1453B);
  static const Color warning = Color(0xFFE0A52B);
  static const Color info = Color(0xFF3B74D1);

  // Dificultad de repaso.
  static const Color reviewAgain = Color(0xFFD1453B);
  static const Color reviewHard = Color(0xFFE0A52B);
  static const Color reviewGood = Color(0xFF1B8A5A);
  static const Color reviewEasy = Color(0xFF3B74D1);
}
