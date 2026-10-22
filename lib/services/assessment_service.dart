import 'dart:math';

import 'package:fsrs/fsrs.dart' as fsrs;

import '../data/demo_content.dart';
import '../models/exercise.dart';
import '../models/lesson.dart';
import '../models/word_progress.dart';

/// Resumen de dominio. Definiciones (las usa también la pantalla):
/// - **Visto**: la clase se abrió y se guardó algún progreso.
/// - **Practicado**: la clase se completó (ejercicios terminados).
/// - **Recordado**: la palabra tiene una tarjeta graduada a "Repaso" cuya
///   estabilidad FSRS es de 7 días o más (el modelo estima que la
///   recordarás al menos una semana después de la última revisión). Una
///   palabra vista una sola vez NUNCA cuenta como recordada.
class MasterySummary {
  final int lessonsTotal;
  final int lessonsSeen;
  final int lessonsPracticed;
  final int wordsUnlocked;
  final int wordsPracticed;
  final int wordsRemembered;
  const MasterySummary({
    required this.lessonsTotal,
    required this.lessonsSeen,
    required this.lessonsPracticed,
    required this.wordsUnlocked,
    required this.wordsPracticed,
    required this.wordsRemembered,
  });
}

class AssessmentService {
  AssessmentService._();

  static const double rememberedStabilityDays = 7;

  static bool isRemembered(WordProgress p) =>
      p.card.state == fsrs.State.review &&
      p.card.lastReview != null &&
      (p.card.stability ?? 0) >= rememberedStabilityDays;

  static MasterySummary mastery({
    required int lessonsTotal,
    required Set<String> lessonsSeenIds,
    required Set<String> lessonsCompletedIds,
    required Iterable<WordProgress> words,
  }) {
    var unlocked = 0, practiced = 0, remembered = 0;
    for (final w in words) {
      unlocked++;
      if (w.practiced || w.card.lastReview != null) practiced++;
      if (isRemembered(w)) remembered++;
    }
    return MasterySummary(
      lessonsTotal: lessonsTotal,
      lessonsSeen: lessonsSeenIds.length,
      lessonsPracticed: lessonsCompletedIds.length,
      wordsUnlocked: unlocked,
      wordsPracticed: practiced,
      wordsRemembered: remembered,
    );
  }

  /// Prueba de unidad: hasta [n] ejercicios (de opción múltiple o de
  /// escribir) tomados de las clases ya completadas de la unidad, en un
  /// orden mezclado pero reproducible con [seed].
  static List<Exercise> buildUnitTest(List<Lesson> lessons,
      {int n = 10, int seed = 1}) {
    final pool = <Exercise>[
      for (final l in lessons)
        for (final e in l.exercises)
          if (e.type == ExerciseType.choice || e.type == ExerciseType.typing) e
    ];
    pool.shuffle(Random(seed));
    return pool.take(n).toList();
  }

  /// Comprobación diferida: palabras desbloqueadas hace al menos
  /// [minAgeDays] días que el alumno ya practicó, de las más antiguas a
  /// las más recientes. Devuelve ids de palabra.
  static List<String> delayedWordIds(Iterable<WordProgress> words, DateTime now,
      {int minAgeDays = 7, int n = 10, int seed = 1}) {
    final ok = words
        .where((w) =>
            now.difference(w.unlockedAt).inDays >= minAgeDays &&
            (w.practiced || w.card.lastReview != null) &&
            !w.wordId.startsWith('d_'))
        .toList()
      ..shuffle(Random(seed));
    return ok.take(n).map((w) => w.wordId).toList();
  }

  /// Pregunta de significado (inglés → español) con 3 distractores.
  static Exercise? meaningQuestion(String wordId, List<String> distractorPool,
      {int seed = 1}) {
    final w = DemoContent.wordById(wordId);
    if (w == null) return null;
    final rnd = Random(seed + wordId.hashCode);
    final wrong = (distractorPool.where((s) => s != w.spanish).toSet().toList()
          ..shuffle(rnd))
        .take(3)
        .toList();
    if (wrong.length < 3) return null;
    final pos = rnd.nextInt(4);
    final options = [...wrong]..insert(pos, w.spanish);
    return Exercise(
      id: 'dc_$wordId',
      prompt: '¿Qué significa "${w.english}"?',
      options: options,
      correctIndex: pos,
      explanation: 'Ejemplo: ${w.exampleEn} (${w.exampleEs})',
    );
  }

  /// Recomendaciones para la siguiente sesión. Reglas (en este orden,
  /// máximo 4):
  /// 1. Hay repasos vencidos → hacerlos primero.
  /// 2. Una habilidad con exactitud < 60 % (con datos suficientes) →
  ///    practicarla más.
  /// 3. El tipo de error más frecuente → practicar ese tipo.
  /// 4. Escucha o lectura sin práctica → probarlas.
  /// 5. Si todo va bien → seguir con la clase siguiente.
  static List<String> recommendations({
    required int dueReviews,
    required Map<String, double?> skillAccuracy,
    required Map<String, int> skillEvents,
    required String? topErrorLabel,
  }) {
    final out = <String>[];
    if (dueReviews > 0) {
      out.add('Tienes $dueReviews repasos vencidos: hazlos primero.');
    }
    skillAccuracy.forEach((skill, acc) {
      if (acc != null && acc < 0.6) {
        out.add('Tu exactitud en ${skillName(skill)} es baja '
            '(${(acc * 100).round()} %): practica más esa habilidad.');
      }
    });
    if (topErrorLabel != null) {
      out.add('Tu error más frecuente es de $topErrorLabel: usa '
          '"Practicar mis errores".');
    }
    for (final s in ['listening', 'reading']) {
      if ((skillEvents[s] ?? 0) == 0) {
        out.add('Aún no has practicado ${skillName(s)}: prueba una sesión corta.');
      }
    }
    if (out.isEmpty) {
      out.add('Vas bien. Sigue con la clase siguiente.');
    }
    return out.take(4).toList();
  }

  static String skillName(String s) => switch (s) {
        'vocabulary' => 'vocabulario',
        'grammar' => 'gramática',
        'reading' => 'lectura',
        'listening' => 'escucha',
        'writing' => 'escritura',
        'pronunciation' => 'reconocimiento de sonidos',
        _ => s,
      };
}
