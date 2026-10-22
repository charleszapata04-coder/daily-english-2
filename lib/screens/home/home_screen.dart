import 'package:flutter/material.dart';
import '../../widgets/motion.dart';
import 'package:flutter/cupertino.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../data/demo_content.dart';
import '../../services/game_service.dart';
import '../../state/app_state.dart';
import '../../theme/app_colors.dart';
import '../../widgets/app_card.dart';
import '../lesson/lesson_screen.dart';
import '../practice/achievements_screen.dart';
import '../practice/dictionary_screen.dart';
import '../practice/listening_screen.dart';
import '../practice/practice_hub_screen.dart';
import '../practice/assessment_screen.dart';
import '../practice/quick_review_screen.dart';
import '../profile/profile_edit_screen.dart';
import '../shell/main_shell.dart';

/// Pantalla principal (diseño renovado): saludo + racha, tarjeta héroe
/// con degradado para continuar la clase, anillo del nivel actual,
/// semana de actividad, repasos, y el camino A0 → C2.
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  static const _levels = ['A0', 'A1', 'A2', 'B1', 'B2', 'C1', 'C2'];
  static const _levelNames = {
    'A0': 'Inicial', 'A1': 'Principiante', 'A2': 'Elemental',
    'B1': 'Intermedio', 'B2': 'Intermedio alto', 'C1': 'Avanzado', 'C2': 'Maestría',
  };

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final lesson = appState.nextLesson;
    final lessonProgress = appState.progressFor(lesson.id);
    final today = DateFormat("EEEE d 'de' MMMM", 'es').format(DateTime.now());
    final name = appState.profile.name.isEmpty ? 'de nuevo' : appState.profile.name;

    // Avance por nivel.
    final totals = <String, int>{};
    final dones = <String, int>{};
    for (final l in DemoContent.allLessons) {
      totals[l.levelCode] = (totals[l.levelCode] ?? 0) + 1;
      if (appState.progressFor(l.id).completed) {
        dones[l.levelCode] = (dones[l.levelCode] ?? 0) + 1;
      }
    }
    double ratioOf(String lv) =>
        (totals[lv] ?? 0) == 0 ? 0 : (dones[lv] ?? 0) / totals[lv]!;
    final current = _levels.firstWhere(
        (lv) => (totals[lv] ?? 0) > 0 && ratioOf(lv) < 1,
        orElse: () => 'C2');
    final week = appState.last30DaysActivity.sublist(23);
    final todayWeekday = DateTime.now().weekday; // 1 = lunes

    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _capitalize(today).toUpperCase(),
                        style: theme.textTheme.bodySmall?.copyWith(
                            letterSpacing: 1.2, fontWeight: FontWeight.w600),
                      ),
                      const SizedBox(height: 2),
                      Text('Hola, $name', style: theme.textTheme.headlineMedium),
                    ],
                  ),
                ),
                _StreakPill(streak: appState.streak),
                const SizedBox(width: 8),
                IconButton(
                  tooltip: 'Modo oscuro / claro',
                  icon: Icon(theme.brightness == Brightness.dark
                      ? CupertinoIcons.sun_max_fill
                      : CupertinoIcons.moon_fill),
                  onPressed: () => appState.updateProfile(
                    themeMode: theme.brightness == Brightness.dark ? 'light' : 'dark',
                  ),
                ),
                GestureDetector(
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const ProfileEditScreen()),
                  ),
                  child: CircleAvatar(
                    radius: 20,
                    backgroundColor: AppColors.primary,
                    child: Text(
                      appState.profile.name.isEmpty
                          ? '?'
                          : appState.profile.name[0].toUpperCase(),
                      style: const TextStyle(
                          color: Colors.white, fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: AppColors.primaryLight,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(
                    appState.streak >= 3 ? CupertinoIcons.flame_fill : CupertinoIcons.lightbulb_fill,
                    color: AppColors.primary,
                    size: 22,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    decoration: BoxDecoration(
                      color: theme.cardTheme.color ?? theme.colorScheme.surface,
                      borderRadius: const BorderRadius.only(
                        topLeft: Radius.circular(4),
                        topRight: Radius.circular(18),
                        bottomLeft: Radius.circular(18),
                        bottomRight: Radius.circular(18),
                      ),
                      border: Border.all(color: theme.dividerColor),
                    ),
                    child: Text(
                      appState.streak >= 3
                          ? '¡${appState.streak} días seguidos! Sigue así, no rompas la racha.'
                          : (appState.dueWordIds.isNotEmpty
                              ? 'Tienes ${appState.dueWordIds.length} palabras para repasar. ¡Dos minutos bastan!'
                              : 'Hoy toca ${appState.personalize(lesson.title).toLowerCase()}. ¡Vamos!'),
                      style: theme.textTheme.bodyMedium?.copyWith(height: 1.35),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            // Tarjeta héroe con degradado.
            FadeSlideIn(
              child: Pressable(
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => LessonScreen(lesson: lesson)),
              ),
              child: Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(26),
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [Color(0xFF14704A), Color(0xFF1B8A5A), Color(0xFF2FB5A0)],
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.primary.withOpacity(isDark ? 0.25 : 0.35),
                      blurRadius: 28,
                      offset: const Offset(0, 14),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      lessonProgress.completed
                          ? 'REPASA LA CLASE'
                          : 'SIGUIENTE CLASE · ${lesson.levelCode}',
                      style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 11,
                          letterSpacing: 1.3,
                          fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      appState.personalize(lesson.title),
                      style: const TextStyle(
                          color: Colors.white,
                          fontSize: 23,
                          height: 1.15,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.4),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      appState.personalize(lesson.objective),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          color: Colors.white, fontSize: 14, height: 1.35),
                    ),
                    const SizedBox(height: 18),
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 18, vertical: 12),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(99),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(CupertinoIcons.play_fill,
                                  size: 15, color: AppColors.primaryDark),
                              const SizedBox(width: 8),
                              Text(
                                lessonProgress.completed ? 'Repasar' : 'Continuar',
                                style: const TextStyle(
                                    color: AppColors.primaryDark,
                                    fontWeight: FontWeight.w700,
                                    fontSize: 15),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 12),
                        Text(
                          '${lesson.wordIds.length} palabras',
                          style: const TextStyle(color: Colors.white70, fontSize: 13),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            ),
            const SizedBox(height: 14),
            // Nivel actual (anillo) + repasos.
            Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  flex: 11,
                  child: AppCard(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      children: [
                        _Ring(value: ratioOf(current), size: 58),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Nivel actual', style: theme.textTheme.bodySmall),
                              Text(current, style: theme.textTheme.titleLarge),
                              Text(_levelNames[current] ?? '',
                                  style: theme.textTheme.bodySmall),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  flex: 9,
                  child: AppCard(
                    padding: const EdgeInsets.all(16),
                    onTap: () => MainShellNavigator.of(context)?.goTo(3),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(CupertinoIcons.arrow_clockwise,
                            color: AppColors.info, size: 20),
                        const SizedBox(height: 8),
                        Text('${appState.dueWordIds.length}',
                            style: theme.textTheme.headlineMedium),
                        Text('Para repasar', style: theme.textTheme.bodySmall),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            // Semana.
            AppCard(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: List.generate(7, (i) {
                  final weekday = ((todayWeekday - 6 + i - 1) % 7 + 7) % 7; // 0 = lunes
                  final done = week[i] > 0;
                  final isToday = i == 6;
                  return Column(
                    children: [
                      Text('LMXJVSD'[weekday], style: theme.textTheme.bodySmall),
                      const SizedBox(height: 6),
                      Container(
                        width: 30,
                        height: 30,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: done
                              ? AppColors.warning
                              : (isToday
                                  ? AppColors.primaryLight
                                  : theme.colorScheme.surfaceContainerHighest),
                          border: isToday && !done
                              ? Border.all(color: AppColors.primary, width: 2)
                              : null,
                        ),
                        child: done
                            ? const Icon(CupertinoIcons.checkmark_alt,
                                size: 16, color: Colors.white)
                            : null,
                      ),
                    ],
                  );
                }),
              ),
            ),
            const SizedBox(height: 14),
            AppCard(
              padding: const EdgeInsets.all(16),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const AchievementsScreen()),
              ),
              child: Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    alignment: Alignment.center,
                    decoration: const BoxDecoration(
                        shape: BoxShape.circle, color: AppColors.primary),
                    child: Text('${appState.userLevel}',
                        style: const TextStyle(
                            color: Colors.white, fontWeight: FontWeight.w800, fontSize: 18)),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        CountUp(
                          value: appState.totalXp,
                          builder: (v) => Text('Nivel de usuario · $v XP',
                              style: theme.textTheme.titleSmall),
                        ),
                        const SizedBox(height: 6),
                        AnimatedBar(
                          value: appState.levelProgress,
                          height: 6,
                          color: AppColors.primary,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  const Icon(CupertinoIcons.chevron_right, size: 16),
                ],
              ),
            ),
            const SizedBox(height: 22),
            Text('Practicar', style: theme.textTheme.titleMedium),
            const SizedBox(height: 10),
            GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              childAspectRatio: 1.9,
              children: [
                _PracticeTile(
                  icon: CupertinoIcons.timer,
                  label: 'Repaso rápido',
                  sub: '2 minutos',
                  color: AppColors.info,
                  page: const QuickReviewScreen(),
                ),
                _PracticeTile(
                  icon: CupertinoIcons.headphones,
                  label: 'Escucha',
                  sub: 'Oye y responde',
                  color: AppColors.primary,
                  page: const ListeningScreen(),
                ),
                _PracticeTile(
                  icon: CupertinoIcons.search,
                  label: 'Diccionario',
                  sub: 'Busca y guarda',
                  color: AppColors.warning,
                  page: const DictionaryScreen(),
                ),
                _PracticeTile(
                  icon: CupertinoIcons.square_stack_3d_up,
                  label: 'Práctica extra',
                  sub: 'Lectura, escribir...',
                  color: AppColors.info,
                  page: const PracticeHubScreen(),
                ),
                _PracticeTile(
                  icon: CupertinoIcons.chart_bar,
                  label: 'Mi dominio',
                  sub: 'Pruebas y errores',
                  color: AppColors.warning,
                  page: const AssessmentScreen(),
                ),
                _PracticeTile(
                  icon: CupertinoIcons.rosette,
                  label: 'Logros',
                  sub: '${appState.game.unlocked.length}/${GameService.all.length}',
                  color: const Color(0xFFB06AE0),
                  page: const AchievementsScreen(),
                ),
              ],
            ),
            const SizedBox(height: 22),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Tu camino', style: theme.textTheme.titleMedium),
                GestureDetector(
                  onTap: () => MainShellNavigator.of(context)?.goTo(1),
                  child: Text('Ver curso',
                      style: theme.textTheme.bodySmall
                          ?.copyWith(color: AppColors.primary, fontWeight: FontWeight.w600)),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                for (final lv in _levels) ...[
                  Expanded(
                    child: _LevelNode(
                      code: lv,
                      ratio: ratioOf(lv),
                      isCurrent: lv == current,
                      available: (totals[lv] ?? 0) > 0,
                    ),
                  ),
                  if (lv != _levels.last) const SizedBox(width: 8),
                ],
              ],
            ),
            const SizedBox(height: 12),
            Text(
              '${appState.completedLessonsCount} de '
              '${DemoContent.course.totalLessons} clases completadas · niveles A0 a C2',
              style: theme.textTheme.bodySmall,
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  String _capitalize(String s) =>
      s.isEmpty ? s : '${s[0].toUpperCase()}${s.substring(1)}';
}

class _StreakPill extends StatelessWidget {
  final int streak;
  const _StreakPill({required this.streak});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.warning.withOpacity(0.16),
        borderRadius: BorderRadius.circular(99),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Pulse(
              child: Icon(CupertinoIcons.flame_fill, color: AppColors.warning, size: 18)),
          const SizedBox(width: 4),
          Text('$streak',
              style: const TextStyle(
                  color: AppColors.warning, fontWeight: FontWeight.w800, fontSize: 15)),
        ],
      ),
    );
  }
}

class _Ring extends StatelessWidget {
  final double value;
  final double size;
  const _Ring({required this.value, required this.size});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          SizedBox.expand(
            child: CircularProgressIndicator(
              value: 1,
              strokeWidth: 7,
              color: theme.colorScheme.surfaceContainerHighest,
            ),
          ),
          TweenAnimationBuilder<double>(
            tween: Tween(end: value.clamp(0.0, 1.0)),
            duration: const Duration(milliseconds: 900),
            curve: Curves.easeOutCubic,
            builder: (_, v, __) => Stack(
              alignment: Alignment.center,
              children: [
                SizedBox.expand(
                  child: CircularProgressIndicator(
                    value: v,
                    strokeWidth: 7,
                    strokeCap: StrokeCap.round,
                    color: AppColors.primary,
                  ),
                ),
                Text('${(v * 100).round()}%',
                    style: theme.textTheme.labelLarge
                        ?.copyWith(fontWeight: FontWeight.w700)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _LevelNode extends StatelessWidget {
  final String code;
  final double ratio;
  final bool isCurrent;
  final bool available;
  const _LevelNode({
    required this.code,
    required this.ratio,
    required this.isCurrent,
    required this.available,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final done = ratio >= 1;
    final Color bg = isCurrent
        ? AppColors.primary
        : done
            ? AppColors.primaryLight
            : theme.colorScheme.surfaceContainerHighest;
    final Color fg = isCurrent
        ? Colors.white
        : done
            ? AppColors.primaryDark
            : theme.textTheme.bodySmall?.color ?? Colors.grey;
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          Text(code,
              style: TextStyle(color: fg, fontWeight: FontWeight.w800, fontSize: 16)),
          const SizedBox(height: 6),
          Icon(
            done
                ? CupertinoIcons.checkmark_circle_fill
                : (isCurrent ? CupertinoIcons.play_fill : CupertinoIcons.lock_fill),
            size: 15,
            color: fg,
          ),
          const SizedBox(height: 4),
          Text(
            done ? '100%' : (isCurrent ? '${(ratio * 100).round()}%' : (available ? '0%' : '—')),
            style: TextStyle(color: fg, fontSize: 11, fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }
}

class _PracticeTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final String sub;
  final Color color;
  final Widget page;
  const _PracticeTile({
    required this.icon,
    required this.label,
    required this.sub,
    required this.color,
    required this.page,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return AppCard(
      padding: const EdgeInsets.all(14),
      onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => page)),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: color.withOpacity(0.16),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: color, size: 20),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: theme.textTheme.titleSmall, maxLines: 1, overflow: TextOverflow.ellipsis),
                Text(sub, style: theme.textTheme.bodySmall, maxLines: 1, overflow: TextOverflow.ellipsis),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
