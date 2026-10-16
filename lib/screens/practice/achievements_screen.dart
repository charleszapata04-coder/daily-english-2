import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../services/game_service.dart';
import '../../state/app_state.dart';
import '../../theme/app_colors.dart';
import '../../widgets/app_card.dart';

/// Nivel de usuario, XP de la semana y todos los logros.
class AchievementsScreen extends StatelessWidget {
  const AchievementsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final theme = Theme.of(context);
    final xp = app.totalXp;
    final lvl = app.userLevel;
    final next = GameService.xpForLevel(lvl + 1);
    final week = app.game.xpLast7;
    final maxXp = week.fold<int>(1, (m, v) => v > m ? v : m);
    final unlocked = app.game.unlocked;

    return Scaffold(
      appBar: AppBar(title: const Text('Logros y nivel')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
          children: [
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 54,
                        height: 54,
                        alignment: Alignment.center,
                        decoration: const BoxDecoration(
                            shape: BoxShape.circle, color: AppColors.primary),
                        child: Text('$lvl',
                            style: const TextStyle(
                                color: Colors.white, fontSize: 22, fontWeight: FontWeight.w800)),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Nivel de usuario $lvl', style: theme.textTheme.titleLarge),
                            Text('$xp / $next XP', style: theme.textTheme.bodySmall),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  LinearProgressIndicator(
                    value: app.levelProgress,
                    minHeight: 8,
                    borderRadius: BorderRadius.circular(6),
                    color: AppColors.primary,
                  ),
                  const SizedBox(height: 18),
                  Text('XP de los últimos 7 días', style: theme.textTheme.labelLarge),
                  const SizedBox(height: 10),
                  SizedBox(
                    height: 70,
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        for (final v in week)
                          Expanded(
                            child: Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 4),
                              child: Container(
                                height: 6 + 60 * v / maxXp,
                                decoration: BoxDecoration(
                                  color: v > 0
                                      ? AppColors.primary
                                      : theme.colorScheme.surfaceContainerHighest,
                                  borderRadius: BorderRadius.circular(6),
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            Text('Logros · ${unlocked.length}/${GameService.all.length}',
                style: theme.textTheme.titleMedium),
            const SizedBox(height: 10),
            GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              childAspectRatio: 1.25,
              children: [
                for (final a in GameService.all)
                  _Badge(a: a, date: unlocked[a.id]),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  final Achievement a;
  final String? date;
  const _Badge({required this.a, required this.date});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final on = date != null;
    return AppCard(
      padding: const EdgeInsets.all(14),
      child: Opacity(
        opacity: on ? 1 : 0.45,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(on ? a.icon : CupertinoIcons.lock_fill,
                color: on ? AppColors.warning : theme.hintColor, size: 28),
            const Spacer(),
            Text(a.title, style: theme.textTheme.titleSmall),
            Text(a.description, style: theme.textTheme.bodySmall, maxLines: 2),
          ],
        ),
      ),
    );
  }
}
