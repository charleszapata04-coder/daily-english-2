import 'package:flutter/material.dart';
import 'package:flutter/cupertino.dart';
import 'package:provider/provider.dart';

import '../../data/demo_content.dart';
import '../../state/app_state.dart';
import '../../theme/app_colors.dart';
import '../../widgets/app_card.dart';
import '../../widgets/progress_bar.dart';
import '../../widgets/stat_tile.dart';

/// Pantalla de progreso. Distingue palabras vistas, en aprendizaje y
/// establecidas según el estado real guardado por el repaso (nunca
/// estadísticas inventadas); los datos provienen del curso de
/// demostración, marcados como tal en pantalla.
class ProgressScreen extends StatelessWidget {
  const ProgressScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Progreso')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        children: [
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
            childAspectRatio: 1.5,
            children: [
              StatTile(
                value: '${appState.completedLessonsCount}',
                label: 'Clases completadas',
                icon: CupertinoIcons.book_fill,
                iconColor: AppColors.primary,
              ),
              StatTile(
                value: '${appState.seenOrBetterWordsCount}',
                label: 'Palabras estudiadas',
                icon: CupertinoIcons.rectangle_stack_fill,
                iconColor: AppColors.info,
              ),
              StatTile(
                value: '${appState.learningWordsCount}',
                label: 'Palabras en aprendizaje',
                icon: CupertinoIcons.graph_square_fill,
                iconColor: AppColors.warning,
              ),
              StatTile(
                value: '${appState.establishedWordsCount}',
                label: 'Palabras establecidas',
                icon: CupertinoIcons.star_fill,
                iconColor: AppColors.success,
              ),
            ],
          ),
          const SizedBox(height: 16),
          AppCard(
            child: Row(
              children: [
                const Icon(CupertinoIcons.flame_fill,
                    color: AppColors.warning, size: 28),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Racha actual', style: theme.textTheme.bodyMedium),
                      Text(
                        '${appState.streak} ${appState.streak == 1 ? "día" : "días"}',
                        style: theme.textTheme.headlineMedium,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Actividad · últimos 7 días', style: theme.textTheme.titleMedium),
                const SizedBox(height: 16),
                _ActivityBars(values: appState.last7DaysActivity),
              ],
            ),
          ),
          const SizedBox(height: 16),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Actividad · últimos 30 días', style: theme.textTheme.titleMedium),
                const SizedBox(height: 4),
                Text(
                  '${appState.last30DaysActivity.fold<int>(0, (a, b) => a + b)} '
                  'acciones (clases y repasos)',
                  style: theme.textTheme.bodySmall,
                ),
                const SizedBox(height: 12),
                SizedBox(
                  height: 120,
                  width: double.infinity,
                  child: CustomPaint(
                    painter: _LineChartPainter(
                      values: appState.last30DaysActivity,
                      lineColor: AppColors.primary,
                      gridColor: theme.dividerTheme.color ?? Colors.grey,
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('hace 30 días', style: theme.textTheme.bodySmall),
                    Text('hoy', style: theme.textTheme.bodySmall),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Estado de tus palabras', style: theme.textTheme.titleMedium),
                const SizedBox(height: 12),
                _StateBar(
                  fresh: appState.wordProgress.length - appState.seenOrBetterWordsCount,
                  learning: appState.learningWordsCount,
                  established: appState.establishedWordsCount,
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Avance del curso', style: theme.textTheme.titleMedium),
                const SizedBox(height: 12),
                AppProgressBar(value: appState.courseProgressRatio),
                const SizedBox(height: 8),
                Text(
                  '${appState.completedLessonsCount} de '
                  '${DemoContent.course.totalLessons} clases '
                  '· niveles A0 a B2',
                  style: theme.textTheme.bodySmall,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ActivityBars extends StatelessWidget {
  final List<int> values; // 7 valores, hace 6 días -> hoy
  const _ActivityBars({required this.values});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final maxValue = values.isEmpty
        ? 1
        : values.reduce((a, b) => a > b ? a : b).clamp(1, 999);
    final labels = _last7DayLabels();

    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: List.generate(values.length, (i) {
        final heightRatio = values[i] / maxValue;
        return Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('${values[i]}', style: theme.textTheme.bodySmall),
                const SizedBox(height: 4),
                Container(
                  height: 60 * (heightRatio.clamp(0.08, 1.0)),
                  decoration: BoxDecoration(
                    color: values[i] > 0
                        ? AppColors.primary
                        : theme.dividerTheme.color,
                    borderRadius: BorderRadius.circular(6),
                  ),
                ),
                const SizedBox(height: 6),
                Text(labels[i], style: theme.textTheme.bodySmall),
              ],
            ),
          ),
        );
      }),
    );
  }

  List<String> _last7DayLabels() {
    const names = ['L', 'M', 'X', 'J', 'V', 'S', 'D'];
    final now = DateTime.now();
    return List.generate(7, (i) {
      final day = now.subtract(Duration(days: 6 - i));
      return names[day.weekday - 1];
    });
  }
}

/// Gráfico de línea simple (sin dependencias) de la actividad diaria.
class _LineChartPainter extends CustomPainter {
  final List<int> values;
  final Color lineColor;
  final Color gridColor;
  _LineChartPainter({
    required this.values,
    required this.lineColor,
    required this.gridColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final grid = Paint()
      ..color = gridColor
      ..strokeWidth = 1;
    for (var i = 0; i <= 2; i++) {
      final y = size.height * i / 2;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), grid);
    }
    if (values.length < 2) return;
    final maxV = values.reduce((a, b) => a > b ? a : b).clamp(1, 9999);
    final step = size.width / (values.length - 1);
    Offset pt(int i) =>
        Offset(i * step, size.height - (values[i] / maxV) * (size.height - 8) - 4);
    final path = Path()..moveTo(pt(0).dx, pt(0).dy);
    for (var i = 1; i < values.length; i++) {
      path.lineTo(pt(i).dx, pt(i).dy);
    }
    final fill = Path.from(path)
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(fill, Paint()..color = lineColor.withOpacity(0.12));
    canvas.drawPath(
      path,
      Paint()
        ..color = lineColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5
        ..strokeJoin = StrokeJoin.round,
    );
    canvas.drawCircle(pt(values.length - 1), 4, Paint()..color = lineColor);
  }

  @override
  bool shouldRepaint(covariant _LineChartPainter old) => old.values != values;
}

/// Barra apilada: nuevas / en aprendizaje / establecidas.
class _StateBar extends StatelessWidget {
  final int fresh;
  final int learning;
  final int established;
  const _StateBar({
    required this.fresh,
    required this.learning,
    required this.established,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final total = fresh + learning + established;
    Widget seg(int n, Color c) => n == 0
        ? const SizedBox.shrink()
        : Expanded(flex: n, child: Container(height: 14, color: c));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(7),
          child: total == 0
              ? Container(height: 14, color: theme.dividerTheme.color)
              : Row(children: [
                  seg(established, AppColors.success),
                  seg(learning, AppColors.warning),
                  seg(fresh, AppColors.info),
                ]),
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 16,
          runSpacing: 4,
          children: [
            Text('Establecidas: $established', style: theme.textTheme.bodySmall),
            Text('Aprendiendo: $learning', style: theme.textTheme.bodySmall),
            Text('Nuevas: $fresh', style: theme.textTheme.bodySmall),
          ],
        ),
      ],
    );
  }
}
