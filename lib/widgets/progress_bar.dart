import 'package:flutter/material.dart';
import '../theme/app_colors.dart';

/// Barra de progreso lineal con esquinas redondeadas, usada para el
/// avance de sesión, de curso y de tarjetas (p.ej. 4 de 20).
class AppProgressBar extends StatelessWidget {
  final double value; // 0.0 - 1.0
  final double height;
  final Color? color;
  final Color? backgroundColor;

  const AppProgressBar({
    super.key,
    required this.value,
    this.height = 8,
    this.color,
    this.backgroundColor,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ClipRRect(
      borderRadius: BorderRadius.circular(height),
      child: LinearProgressIndicator(
        value: value.clamp(0.0, 1.0),
        minHeight: height,
        backgroundColor:
            backgroundColor ?? theme.dividerTheme.color?.withOpacity(0.6),
        valueColor: AlwaysStoppedAnimation<Color>(color ?? AppColors.primary),
      ),
    );
  }
}
