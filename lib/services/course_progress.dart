/// Lógica PURA de desbloqueo de clases y vocabulario: ninguna función de
/// este archivo toca Flutter, almacenamiento ni el reloj del sistema sin
/// que se le pase explícitamente, así que se puede probar con datos de
/// ejemplo sin mocks ni bindings (ver test/course_progress_test.dart).
///
/// Regla central (pedida en la mejora de vocabulario/repetición
/// espaciada): una clase está desbloqueada si ya se completó, o si es
/// la "clase de hoy" (la primera sin completar, en el orden del curso).
/// Las clases posteriores permanecen bloqueadas, y por lo tanto también
/// sus palabras — así nunca aparece vocabulario de una clase futura en
/// Vocabulario ni en el Repaso.
class LessonLike {
  final String id;
  final List<String> wordIds;
  const LessonLike({required this.id, required this.wordIds});
}

class CourseProgress {
  CourseProgress._();

  /// La "clase de hoy": la primera lección (en el orden dado) que no
  /// está en [completedLessonIds]. Si todas están completas, devuelve la
  /// última (para repasar), igual que el comportamiento histórico de
  /// `AppState.nextLesson`.
  static String nextLessonId(
    List<LessonLike> allLessons,
    Set<String> completedLessonIds,
  ) {
    for (final lesson in allLessons) {
      if (!completedLessonIds.contains(lesson.id)) return lesson.id;
    }
    return allLessons.last.id;
  }

  /// Lecciones desbloqueadas: todas las completadas + la clase de hoy.
  /// Una lección más allá de la clase de hoy NUNCA aparece aquí, aunque
  /// el curso permita verla en la lista (se muestra con candado).
  static List<String> unlockedLessonIds(
    List<LessonLike> allLessons,
    Set<String> completedLessonIds,
  ) {
    final today = nextLessonId(allLessons, completedLessonIds);
    final unlocked = <String>[];
    for (final lesson in allLessons) {
      unlocked.add(lesson.id);
      if (lesson.id == today) break;
    }
    return unlocked;
  }

  /// Todas las palabras referenciadas por las lecciones desbloqueadas
  /// (incluye repeticiones de refuerzo en clases posteriores, no solo la
  /// clase de origen de cada palabra).
  static Set<String> unlockedWordIds(
    List<LessonLike> allLessons,
    Set<String> completedLessonIds,
  ) {
    final unlockedLessons = unlockedLessonIds(allLessons, completedLessonIds).toSet();
    final words = <String>{};
    for (final lesson in allLessons) {
      if (unlockedLessons.contains(lesson.id)) {
        words.addAll(lesson.wordIds);
      }
    }
    return words;
  }

  /// Clase de ORIGEN de cada palabra: la primera lección (en el orden
  /// dado) cuyo `wordIds` la contiene. Una palabra reutilizada como
  /// refuerzo en clases posteriores sigue teniendo una sola tarjeta de
  /// progreso, asociada siempre a su primera aparición.
  static Map<String, String> wordOrigins(List<LessonLike> allLessons) {
    final origins = <String, String>{};
    for (final lesson in allLessons) {
      for (final wordId in lesson.wordIds) {
        origins.putIfAbsent(wordId, () => lesson.id);
      }
    }
    return origins;
  }
}
