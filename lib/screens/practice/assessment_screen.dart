import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../data/demo_content.dart';
import '../../data/production_prompts.dart';
import '../../models/exercise.dart';
import '../../models/lesson.dart';
import '../../services/assessment_service.dart';
import '../../services/feedback_service.dart';
import '../../services/practice_log.dart';
import '../../state/app_state.dart';
import '../../widgets/app_card.dart';
import 'exercise_quiz_screen.dart';

/// "Mi dominio": panel visto / practicado / recordado, pruebas por unidad,
/// comprobación diferida y práctica de errores recurrentes.
/// Las etiquetas de nivel son orientativas: completar clases NO prueba
/// que se haya alcanzado un nivel.
class AssessmentScreen extends StatefulWidget {
  const AssessmentScreen({super.key});

  @override
  State<AssessmentScreen> createState() => _AssessmentScreenState();
}

class _AssessmentScreenState extends State<AssessmentScreen> {
  @override
  void initState() {
    super.initState();
    PracticeLog.instance.load();
  }

  Set<String> _completed(AppState s) => s.lessonProgress.values
      .where((p) => p.completed)
      .map((p) => p.lessonId)
      .toSet();

  void _open(Widget page) =>
      Navigator.of(context).push(MaterialPageRoute(builder: (_) => page));

  void _unitTest(AppState s, String unitId, String title, List<Lesson> lessons) {
    final seed = DateTime.now().difference(DateTime(2024)).inDays;
    final ex = AssessmentService.buildUnitTest(lessons, seed: seed);
    _open(ExerciseQuizScreen(
      title: 'Prueba: $title',
      exercises: ex,
      refOf: (e) {
        for (final l in lessons) {
          if (l.exercises.any((x) => x.id == e.id)) return '${l.id}|${e.id}';
        }
        return null;
      },
      onFinished: (c, t) => PracticeLog.instance.recordTest('unit', unitId, c, t),
    ));
  }

  void _delayed(AppState s) {
    final now = DateTime.now();
    final ids = AssessmentService.delayedWordIds(s.wordProgress.values, now,
        seed: now.difference(DateTime(2024)).inDays);
    final pool = [
      for (final id in s.wordProgress.keys)
        if (DemoContent.wordById(id) != null) DemoContent.wordById(id)!.spanish
    ];
    final ex = [
      for (final id in ids)
        if (AssessmentService.meaningQuestion(id, pool) != null)
          AssessmentService.meaningQuestion(id, pool)!
    ];
    if (ex.length < 4) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Aún no hay suficientes palabras practicadas hace 7 días o más.'),
      ));
      return;
    }
    _open(ExerciseQuizScreen(
      title: 'Comprobación diferida',
      exercises: ex,
      onFinished: (c, t) => PracticeLog.instance.recordTest('delayed', 'words', c, t),
    ));
  }

  List<Exercise> _errorExercises() {
    final out = <Exercise>[];
    for (final ref in PracticeLog.instance.pendingErrorRefs()) {
      if (out.length >= 8) break;
      if (ref.startsWith('pr:')) {
        final id = ref.substring(3);
        final matches = ProductionPrompts.all.where((p) => p.id == id).toList();
        if (matches.isEmpty || matches.first.kind == 'open') continue;
        final p = matches.first;
        out.add(Exercise(
          id: ref,
          prompt: '${p.prompt}${p.sentence == null ? '' : '\n${p.sentence}'}',
          type: ExerciseType.typing,
          answer: p.answers.join('|'),
          explanation: 'Modelo: ${p.model}',
        ));
        continue;
      }
      final parts = ref.split('|');
      if (parts.length != 2) continue;
      final lesson = DemoContent.lessonById(parts[0]);
      if (lesson == null) continue;
      final m = lesson.exercises.where((e) => e.id == parts[1]).toList();
      if (m.isEmpty) continue;
      if (m.first.type == ExerciseType.choice || m.first.type == ExerciseType.typing) {
        out.add(m.first);
      }
    }
    return out;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final s = context.watch<AppState>();
    return Scaffold(
      appBar: AppBar(title: const Text('Mi dominio')),
      body: AnimatedBuilder(
        animation: PracticeLog.instance,
        builder: (context, _) {
          final log = PracticeLog.instance;
          final done = _completed(s);
          final m = AssessmentService.mastery(
            lessonsTotal: DemoContent.allLessons.length,
            lessonsSeenIds: s.lessonProgress.keys.toSet(),
            lessonsCompletedIds: done,
            words: s.wordProgress.values,
          );
          const skills = ['vocabulary', 'grammar', 'reading', 'listening', 'writing', 'pronunciation'];
          final acc = {for (final k in skills) k: log.accuracy(k)};
          final cnt = {for (final k in skills) k: log.eventCount(k)};
          final errs = log.errorCounts();
          ErrorType? top;
          errs.forEach((t, n) {
            if (top == null || n > (errs[top] ?? 0)) top = t;
          });
          final recs = AssessmentService.recommendations(
            dueReviews: s.dueWordIds.length,
            skillAccuracy: acc,
            skillEvents: cnt,
            topErrorLabel: top?.label.toLowerCase(),
          );
          final pending = _errorExercises();
          return ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Text('Qué has visto, practicado y recordado', style: theme.textTheme.titleMedium),
              const SizedBox(height: 8),
              AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Clases: ${m.lessonsSeen} vistas · ${m.lessonsPracticed} completadas · de ${m.lessonsTotal}'),
                    const SizedBox(height: 6),
                    Text('Palabras: ${m.wordsUnlocked} desbloqueadas · ${m.wordsPracticed} practicadas · ${m.wordsRemembered} recordadas'),
                    const SizedBox(height: 8),
                    Text(
                      '"Recordada" = tarjeta en Repaso con memoria estimada de 7 días o más. '
                      'Ver una palabra una vez no la cuenta como recordada.',
                      style: theme.textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Text('Habilidades', style: theme.textTheme.titleMedium),
              const SizedBox(height: 8),
              AppCard(
                child: Column(children: [
                  for (final k in skills)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 3),
                      child: Row(children: [
                        Expanded(child: Text(AssessmentService.skillName(k))),
                        Text(acc[k] == null
                            ? 'datos insuficientes (${cnt[k]}/5)'
                            : '${(acc[k]! * 100).round()} %'),
                      ]),
                    ),
                  const SizedBox(height: 6),
                  Text(
                    'Exactitud sobre tus últimos 50 intentos, solo con 5 o más intentos. '
                    'Es una guía, no una certificación de nivel.',
                    style: theme.textTheme.bodySmall,
                  ),
                ]),
              ),
              const SizedBox(height: 16),
              Text('Para tu próxima sesión', style: theme.textTheme.titleMedium),
              const SizedBox(height: 6),
              for (final r in recs) Text('• $r', style: theme.textTheme.bodyMedium),
              const SizedBox(height: 18),
              Text('Practicar mis errores', style: theme.textTheme.titleMedium),
              const SizedBox(height: 6),
              if (errs.isEmpty)
                Text('No tienes errores pendientes.', style: theme.textTheme.bodyMedium)
              else ...[
                Text(errs.entries.map((e) => '${e.key.label}: ${e.value}').join(' · '),
                    style: theme.textTheme.bodyMedium),
                const SizedBox(height: 8),
                FilledButton(
                  onPressed: pending.isEmpty
                      ? null
                      : () => _open(ExerciseQuizScreen(
                            title: 'Mis errores',
                            exercises: pending,
                            refOf: (e) => e.id.startsWith('pr:')
                                ? e.id
                                : _refFor(e),
                          )),
                  child: Text(pending.isEmpty ? 'Sin ejercicios disponibles' : 'Practicar ${pending.length} ejercicios'),
                ),
              ],
              const SizedBox(height: 18),
              Text('Comprobación diferida', style: theme.textTheme.titleMedium),
              const SizedBox(height: 6),
              Text(
                'Preguntas sobre palabras que practicaste hace 7 días o más, para medir lo que de verdad recuerdas.',
                style: theme.textTheme.bodyMedium,
              ),
              const SizedBox(height: 8),
              OutlinedButton(onPressed: () => _delayed(s), child: const Text('Empezar')),
              const SizedBox(height: 18),
              Text('Pruebas por unidad', style: theme.textTheme.titleMedium),
              const SizedBox(height: 6),
              ..._unitTiles(s, done, log),
            ],
          );
        },
      ),
    );
  }

  String? _refFor(Exercise e) {
    for (final l in DemoContent.allLessons) {
      if (l.exercises.any((x) => x.id == e.id)) return '${l.id}|${e.id}';
    }
    return null;
  }

  List<Widget> _unitTiles(AppState s, Set<String> done, PracticeLog log) {
    final theme = Theme.of(context);
    final tiles = <Widget>[];
    for (final u in DemoContent.units) {
      final lessons = [
        for (final id in u.lessonIds)
          if (done.contains(id) && DemoContent.lessonById(id) != null)
            DemoContent.lessonById(id)!
      ];
      if (lessons.isEmpty) continue;
      final best = log.bestUnitScore(u.id);
      tiles.add(Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: AppCard(
          onTap: () => _unitTest(s, u.id, u.title, lessons),
          child: Row(children: [
            Expanded(child: Text(u.title, style: theme.textTheme.bodyLarge)),
            Text(best == null ? 'sin intentar' : 'mejor: ${(best * 100).round()} %',
                style: theme.textTheme.bodySmall),
            const SizedBox(width: 6),
            const Icon(CupertinoIcons.chevron_right, size: 16),
          ]),
        ),
      ));
    }
    if (tiles.isEmpty) {
      tiles.add(Text('Completa al menos una clase para desbloquear la prueba de su unidad.',
          style: theme.textTheme.bodyMedium));
    }
    return tiles;
  }
}
