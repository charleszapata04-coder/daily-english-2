import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:fsrs/fsrs.dart' as fsrs;

import '../data/demo_content.dart';
import '../models/exercise.dart';
import '../models/lesson.dart';
import '../models/lesson_progress.dart';
import '../models/review_record.dart';
import '../models/user_profile.dart';
import '../models/word_progress.dart';
import '../services/course_progress.dart';
import '../services/fsrs_service.dart';
import '../services/game_service.dart';
import '../services/reminder_service.dart';
import '../services/personalization_service.dart';
import '../services/progress_service.dart';
import '../services/storage_service.dart';
import '../services/streak_service.dart';

/// Estado global de la app (ChangeNotifier + Provider). Es la ÚNICA capa
/// que las pantallas usan para leer/escribir datos: las pantallas nunca
/// llaman a los servicios directamente, siempre pasan por aquí. Esto es
/// lo que garantiza el requisito central de la mejora de vocabulario:
/// Clase, Vocabulario y Repaso leen y escriben exactamente el mismo
/// `wordProgress`, así que nunca pueden desincronizarse entre sí.
class AppState extends ChangeNotifier {
  final StorageService _storage = StorageService();
  late final ProgressService _progress = ProgressService(_storage);
  late final StreakService _streakService = StreakService(_storage);
  final FsrsService _fsrs = FsrsService();
  late final GameService game = GameService(_storage);

  /// Logros recién desbloqueados que la UI aún no mostró.
  final List<Achievement> _newAchievements = [];

  /// XP ganado en la última clase terminada (lo muestra el resumen).
  int lastLessonXp = 0;

  bool _loading = true;
  bool get loading => _loading;

  UserProfile profile = UserProfile.empty();
  int streak = 0;
  Map<String, LessonProgress> lessonProgress = {};

  /// Progreso de CADA palabra desbloqueada (nunca de las bloqueadas: no
  /// se crea una tarjeta hasta que su clase es accesible). Única fuente
  /// de verdad para Vocabulario, Clase y Repaso.
  Map<String, WordProgress> wordProgress = {};

  List<int> last7DaysActivity = List.filled(7, 0);
  List<int> last30DaysActivity = List.filled(30, 0);

  /// Palabras falladas (en Repaso con "Otra vez" o en ejercicios de clase)
  /// que siguen pendientes de superar: wordId -> número de fallos.
  Map<String, int> mistakes = {};

  /// Carga todo el estado persistido. Se llama una vez al iniciar la app.
  /// Texto del error si la carga inicial falló (se muestra en pantalla en
  /// vez de dejar la app pegada en el logo).
  String? bootError;

  Future<void> bootstrap() async {
    try {
      await _bootstrap().timeout(const Duration(seconds: 25));
    } catch (e, st) {
      bootError = '$e\n\n${st.toString().split('\n').take(6).join('\n')}';
      _loading = false;
      notifyListeners();
    }
  }

  Future<void> _bootstrap() async {
    bootError = null;
    final storedProfile = await _storage.readProfile();
    if (storedProfile != null) {
      profile = UserProfile.fromJson(storedProfile);
    }
    streak = await _streakService.currentStreak();
    lessonProgress = await _progress.loadLessonProgress();
    _epoch++;
    wordProgress = await _progress.loadWordProgress();
    last7DaysActivity = await _progress.last7DaysActivity();
    last30DaysActivity = await _progress.activityLastDays(30);
    mistakes = await _progress.loadMistakes();
    await game.load();
    if (game.reminderEnabled) {
      // ignore: discarded_futures
      ReminderService.instance.schedule(game.reminderHour, game.reminderMinute);
    }

    // Desbloquea (si falta) el vocabulario de las clases ya accesibles.
    // En el primer arranque esto crea las tarjetas de la clase 1; en
    // arranques posteriores es una operación idempotente (no duplica
    // nada ya creado).
    await _syncUnlockedWords();

    _loading = false;
    notifyListeners();
  }

  // ------------------------------ Respaldo ------------------------------

  /// Todo el progreso y el perfil como un texto JSON que el alumno puede
  /// copiar y guardar donde quiera (no hay servidor: el respaldo es manual).
  Future<String> exportBackup() async {
    final data = await _storage.exportAll();
    return jsonEncode({'app': 'daily_english', 'version': 1, 'data': data});
  }

  /// Restaura un respaldo creado con [exportBackup]. Devuelve `false` (sin
  /// tocar nada) si el texto no es un respaldo válido.
  Future<bool> importBackup(String text) async {
    try {
      final decoded = jsonDecode(text.trim());
      if (decoded is! Map<String, dynamic> ||
          decoded['app'] != 'daily_english' ||
          decoded['data'] is! Map<String, dynamic>) {
        return false;
      }
      final data = decoded['data'] as Map<String, dynamic>;
      if (data['profile'] is! String) return false;
      await _storage.importAll(data);
    } catch (_) {
      return false;
    }
    await bootstrap();
    return true;
  }

  // ----------------------------- Onboarding -----------------------------

  Future<void> saveOnboarding({
    required String name,
    required int age,
    required StartingLevel level,
    required String dailyGoalId,
  }) async {
    profile = profile.copyWith(
      name: name,
      age: age,
      level: level,
      dailyGoalId: dailyGoalId,
      onboardingComplete: true,
    );
    await _storage.writeProfile(profile.toJson());
    notifyListeners();
  }

  /// Edita nombre/edad/nivel/objetivo/límites desde la pantalla de
  /// perfil. Al guardar, cualquier pantalla que lea `profile` se
  /// actualiza automáticamente (una sola fuente central de datos).
  Future<void> updateProfile({
    String? name,
    int? age,
    StartingLevel? level,
    String? dailyGoalId,
    int? newCardsDailyLimit,
    int? reviewDailyLimit,
    double? textScale,
    String? themeMode,
  }) async {
    profile = profile.copyWith(
      name: name,
      age: age,
      level: level,
      dailyGoalId: dailyGoalId,
      newCardsDailyLimit: newCardsDailyLimit,
      reviewDailyLimit: reviewDailyLimit,
      textScale: textScale,
      themeMode: themeMode,
    );
    await _storage.writeProfile(profile.toJson());
    notifyListeners();
  }

  /// Sustituye las variables de personalización (`{{userName}}`,
  /// `{{userAge}}`, `{{userAgeInWords}}`) de un texto de clase usando el
  /// perfil actual.
  String personalize(String template) =>
      PersonalizationService.apply(template, profile);

  List<String> personalizeAll(List<String> templates) =>
      PersonalizationService.applyAll(templates, profile);

  // ------------------------- Racha y actividad -------------------------

  Future<void> registerStudyActivity() async {
    streak = await _streakService.registerStudyToday();
    last7DaysActivity = await _progress.last7DaysActivity();
    last30DaysActivity = await _progress.activityLastDays(30);
    notifyListeners();
  }

  // ------------------- Desbloqueo de clases y palabras -------------------

  List<LessonLike> get _lessonLikes => DemoContent.allLessons
      .map((l) => LessonLike(id: l.id, wordIds: l.wordIds))
      .toList(growable: false);

  Set<String> get _completedLessonIds => lessonProgress.values
      .where((p) => p.completed)
      .map((p) => p.lessonId)
      .toSet();

  /// Ids de las clases accesibles ahora mismo: todas las completadas más
  /// la "clase de hoy". Una clase más allá de esa nunca aparece aquí
  /// (ver services/course_progress.dart para la regla exacta).
  // Cachés (se invalidan cuando cambia el progreso de clases).
  int _epoch = 0;
  int _ulEpoch = -1;
  Set<String> _ulCache = {};
  int _uwEpoch = -1;
  Set<String> _uwCache = {};
  int _nlEpoch = -1;
  Lesson? _nlCache;
  static final List<LessonLike> _likes = DemoContent.allLessons
      .map((l) => LessonLike(id: l.id, wordIds: l.wordIds))
      .toList(growable: false);

  Set<String> get unlockedLessonIds {
    if (_ulEpoch != _epoch) {
      _ulCache = CourseProgress.unlockedLessonIds(_likes, _completedLessonIds).toSet();
      _ulEpoch = _epoch;
    }
    return _ulCache;
  }

  bool isLessonUnlocked(String lessonId) => unlockedLessonIds.contains(lessonId);

  /// Todas las palabras referenciadas por las clases accesibles (incluye
  /// repeticiones de refuerzo, no solo las de origen).
  Set<String> get unlockedWordIds {
    if (_uwEpoch != _epoch) {
      _uwCache = CourseProgress.unlockedWordIds(_likes, _completedLessonIds);
      _uwEpoch = _epoch;
    }
    // Las palabras del diccionario ya aprendidas (mini-clase completada)
    // también cuentan como desbloqueadas para Repaso, Escucha, etc.
    return {
      ..._uwCache,
      for (final id in wordProgress.keys)
        if (id.startsWith('d_')) id,
    };
  }

  /// La "clase de hoy": la primera lección sin completar, en el orden
  /// del curso; si ya se completaron todas, se vuelve a mostrar la
  /// última para repasar.
  Lesson get nextLesson {
    if (_nlEpoch != _epoch || _nlCache == null) {
      final id = CourseProgress.nextLessonId(_likes, _completedLessonIds);
      _nlCache = DemoContent.lessonById(id) ?? DemoContent.allLessons.last;
      _nlEpoch = _epoch;
    }
    return _nlCache!;
  }

  /// Guarda en disco lo pendiente (al pasar a segundo plano).
  Future<void> flush() => _storage.flush();

  /// Crea (si faltan) las tarjetas de progreso de cada palabra cuya
  /// clase de ORIGEN ya es accesible. Es idempotente: si la tarjeta ya
  /// existe, no la toca — así nunca se duplican ni se reinicia el
  /// progreso de una palabra al reabrir una clase o al recalcular el
  /// desbloqueo.
  Future<void> _syncUnlockedWords() async {
    final origins = DemoContent.wordOriginLessonId;
    final unlocked = unlockedLessonIds;
    final now = DateTime.now();
    final newEntries = <WordProgress>[];

    for (final lessonId in unlocked) {
      final lesson = DemoContent.lessonById(lessonId);
      if (lesson == null) continue;
      for (final wordId in lesson.wordIds) {
        if (origins[wordId] != lessonId) continue;
        if (wordProgress.containsKey(wordId)) continue;
        final entry = WordProgress.newCard(
          wordId: wordId,
          originLessonId: lessonId,
          unlockedAt: now,
        );
        wordProgress[wordId] = entry;
        newEntries.add(entry);
      }
    }

    if (newEntries.isNotEmpty) {
      await _progress.saveWordProgressBatch(newEntries);
    }
  }

  // ----------------------------- Vocabulario -----------------------------

  WordProgress? progressForWord(String wordId) => wordProgress[wordId];

  /// Palabras de la clase de hoy ("Vocabulario de hoy"), en el mismo
  /// orden en que la clase las introduce.
  List<String> get todayWordIds => nextLesson.wordIds;

  /// Clases ya completadas, para "Vocabulario anterior" (agrupado por
  /// clase/unidad, nunca incluye la clase de hoy ni clases futuras).
  List<Lesson> get previousUnlockedLessons {
    final completed = _completedLessonIds;
    return DemoContent.allLessons.where((l) => completed.contains(l.id)).toList();
  }

  /// El estudiante marcó manualmente la palabra como "practicada" desde
  /// la pantalla de vocabulario. Nunca afecta al planificador FSRS: solo
  /// calificar en Repaso hace eso.
  Future<void> markWordPracticed(String wordId) async {
    final current = wordProgress[wordId];
    if (current == null) return;
    final updated = current.copyWith(practiced: true);
    wordProgress[wordId] = updated;
    await _progress.saveWordProgress(updated);
    notifyListeners();
  }

  // ------------------------------- Repaso -------------------------------

  /// Palabras con un repaso vencido (ya se calificaron antes, y su
  /// próxima fecha ya pasó), ordenadas por fecha de vencimiento. NO
  /// incluye palabras nuevas ni palabras de clases bloqueadas.
  List<String> get dueReviewWordIds {
    final now = DateTime.now();
    final unlocked = unlockedWordIds;
    final due = wordProgress.values
        .where((p) => unlocked.contains(p.wordId) && p.isDueForReview(now))
        .toList()
      ..sort((a, b) => a.card.due.compareTo(b.card.due));
    return due.map((p) => p.wordId).toList(growable: false);
  }

  /// Palabras nuevas (nunca calificadas) de la clase de hoy, disponibles
  /// para entrar a la cola de repaso como tarjetas nuevas.
  List<String> get newWordIdsToday {
    return todayWordIds.where((id) {
      final p = wordProgress[id];
      return p != null && p.isNew;
    }).toList(growable: false);
  }

  /// Alias usado por Inicio para el contador "Repasos pendientes": el
  /// total REAL de vencidas, sin recortar por el límite diario (el
  /// límite solo decide cuántas se procesan por sesión, no cuántas
  /// existen).
  List<String> get dueWordIds => dueReviewWordIds;

  /// Cola real de una sesión de Repaso: primero las vencidas (hasta
  /// `reviewDailyLimit`), luego las nuevas del día (hasta
  /// `newCardsDailyLimit`). Nunca fuerza al alumno a hacerlas todas de
  /// una vez si hay más pendientes de las que entran en el límite.
  List<String> buildReviewQueue() {
    final due = dueReviewWordIds.take(profile.reviewDailyLimit);
    final dictNew = wordProgress.values
        .where((p) => p.wordId.startsWith('d_') && p.isNew)
        .map((p) => p.wordId);
    final news = [...newWordIdsToday, ...dictNew].take(profile.newCardsDailyLimit);
    return [...due, ...news];
  }

  /// Vista previa (sin aplicar nada) de a qué fecha quedaría programada
  /// cada calificación posible, para mostrarla junto a los botones de
  /// Repaso, como en Anki.
  Map<fsrs.Rating, DateTime> previewDueDates(String wordId) {
    final current = wordProgress[wordId];
    if (current == null) return {};
    return _fsrs.previewDueDates(current.card, at: DateTime.now());
  }

  /// Aplica una calificación real (Otra vez/Difícil/Bien/Fácil) usando
  /// FSRS y registra el historial. Nunca marca como recordada una
  /// palabra que el alumno no calificó (no hay avance automático).
  Future<void> reviewWord(String wordId, fsrs.Rating rating) async {
    final current = wordProgress[wordId];
    if (current == null) return;
    final now = DateTime.now();
    final updatedCard = _fsrs.review(current.card, rating, at: now);
    final updated = current.copyWith(card: updatedCard);
    wordProgress[wordId] = updated;
    await _progress.saveWordProgress(updated);
    await _progress.recordReview(
      ReviewRecord(
        wordId: wordId,
        reviewedAt: now,
        rating: rating,
        dueAfter: updatedCard.due,
        stateAfter: updatedCard.state,
        stabilityAfter: updatedCard.stability,
        difficultyAfter: updatedCard.difficulty,
      ),
    );
    if (rating == fsrs.Rating.again) {
      await recordMistake(wordId);
    } else if (rating == fsrs.Rating.good || rating == fsrs.Rating.easy) {
      await clearMistake(wordId);
    }
    await game.addXp(const {
      fsrs.Rating.again: 1,
      fsrs.Rating.hard: 3,
      fsrs.Rating.good: 5,
      fsrs.Rating.easy: 6,
    }[rating]!);
    await registerStudyActivity();
    await _checkAchievements();
    notifyListeners();
  }

  // --------------------------- Repaso de errores ---------------------------

  /// Palabras con fallos pendientes que ya están desbloqueadas, las más
  /// falladas primero.
  List<String> get mistakeWordIds {
    final unlocked = unlockedWordIds;
    final ids = mistakes.entries
        .where((e) => e.value > 0 && unlocked.contains(e.key))
        .toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    return ids.map((e) => e.key).toList(growable: false);
  }

  Future<void> recordMistake(String wordId) async {
    mistakes[wordId] = (mistakes[wordId] ?? 0) + 1;
    await _progress.saveMistakes(mistakes);
    notifyListeners();
  }

  Future<void> clearMistake(String wordId) async {
    if (mistakes.remove(wordId) == null) return;
    await _progress.saveMistakes(mistakes);
    notifyListeners();
  }

  /// Un ejercicio de clase salió mal: anota como fallos las palabras de la
  /// clase que aparecen en el enunciado o en la respuesta correcta.
  Future<void> recordExerciseMistake(Lesson lesson, Exercise exercise) async {
    final text = [
      exercise.prompt,
      exercise.answer ?? '',
      if (exercise.options.isNotEmpty) exercise.options[exercise.correctIndex],
      exercise.tokens.join(' '),
      ...exercise.pairs.map((p) => '${p.english} ${p.spanish}'),
    ].join(' ').toLowerCase();
    var changed = false;
    for (final id in lesson.wordIds) {
      final w = DemoContent.wordById(id);
      if (w == null) continue;
      final pattern = RegExp('\\b${RegExp.escape(w.english.toLowerCase())}\\b');
      if (pattern.hasMatch(text)) {
        mistakes[id] = (mistakes[id] ?? 0) + 1;
        changed = true;
      }
    }
    if (changed) {
      await _progress.saveMistakes(mistakes);
      notifyListeners();
    }
  }

  // ----------------------------- Test de nivel -----------------------------

  /// Marca como completadas todas las clases anteriores a [lessonId] para
  /// empezar el curso desde ahí (resultado del test de nivel).
  Future<void> startFromLesson(String lessonId) async {
    final all = DemoContent.allLessons;
    final target = all.indexWhere((l) => l.id == lessonId);
    if (target < 0) return;
    final now = DateTime.now();
    for (var i = 0; i < target; i++) {
      final l = all[i];
      if (lessonProgress[l.id]?.completed ?? false) continue;
      final updated = LessonProgress(
        lessonId: l.id,
        completed: true,
        exercisesTotal: 0,
        exercisesCorrect: 0,
        completedAt: now,
      );
      lessonProgress[l.id] = updated;
      _epoch++;
      await _progress.saveLessonProgress(updated);
    }
    await _syncUnlockedWords();
    notifyListeners();
  }

  int get establishedWordsCount =>
      wordProgress.values.where((p) => p.isEstablished).length;

  int get learningWordsCount => wordProgress.values
      .where((p) => !p.isNew && !p.isEstablished)
      .length;

  int get seenOrBetterWordsCount =>
      wordProgress.values.where((p) => !p.isNew).length;

  // ------------------------------ Lecciones ------------------------------

  LessonProgress progressFor(String lessonId) =>
      lessonProgress[lessonId] ??
      LessonProgress(
        lessonId: lessonId,
        completed: false,
        exercisesTotal: 0,
        exercisesCorrect: 0,
      );

  /// Completar una clase: guarda su resultado y desbloquea la siguiente
  /// (sin duplicar nada si la clase ya estaba completada — volver a
  /// terminarla no vuelve a crear tarjetas de las palabras que ya
  /// tenían progreso).
  Future<void> saveLessonResult({
    required String lessonId,
    required int exercisesTotal,
    required int exercisesCorrect,
  }) async {
    final repeat = lessonProgress[lessonId]?.completed == true;
    final perfect = exercisesTotal > 0 && exercisesCorrect == exercisesTotal;
    final base = 20 + 3 * exercisesCorrect + (perfect ? 10 : 0);
    lastLessonXp = repeat ? (base / 3).round() : base;
    await game.addXp(lastLessonXp);
    final updated = LessonProgress(
      lessonId: lessonId,
      completed: true,
      exercisesTotal: exercisesTotal,
      exercisesCorrect: exercisesCorrect,
      completedAt: DateTime.now(),
    );
    lessonProgress[lessonId] = updated;
    _epoch++;
    await _progress.saveLessonProgress(updated);
    await _syncUnlockedWords();
    await registerStudyActivity();
    await _checkAchievements(perfect: perfect);
    notifyListeners();
  }

  // ----------------------- XP, logros, favoritos -----------------------

  int get totalXp => game.totalXp;
  int get userLevel => GameService.levelFor(game.totalXp);
  double get levelProgress => GameService.levelProgress(game.totalXp);

  Future<void> awardXp(int amount) async {
    await game.addXp(amount);
    await _checkAchievements();
    notifyListeners();
  }

  Future<void> _checkAchievements({bool perfect = false}) async {
    final levels = <String>{};
    for (final l in DemoContent.allLessons) {
      if (lessonProgress[l.id]?.completed == true) levels.add(l.levelCode);
    }
    final fresh = await game.check(GameSnapshot(
      lessonsCompleted: completedLessonsCount,
      streak: streak,
      wordsUnlocked: wordProgress.length,
      totalXp: game.totalXp,
      perfectLesson: perfect,
      completedLevels: levels,
    ));
    _newAchievements.addAll(fresh);
  }

  /// Devuelve (y vacía) los logros nuevos pendientes de mostrar.
  List<Achievement> takeNewAchievements() {
    final out = List<Achievement>.of(_newAchievements);
    _newAchievements.clear();
    return out;
  }

  bool get autoNarrate => game.autoNarrate;

  bool isDictDone(String id) => game.dictDone.contains(id);
  int get dictDoneCount => game.dictDone.length;

  Future<bool> completeDictEntry(String id) async {
    final first = await game.markDictDone(id);
    // Vincula la palabra al repaso espaciado (FSRS): entra como tarjeta nueva.
    if (!wordProgress.containsKey(id)) {
      final entry = WordProgress.newCard(
        wordId: id,
        originLessonId: 'dictionary',
        unlockedAt: DateTime.now(),
      );
      wordProgress[id] = entry;
      await _progress.saveWordProgress(entry);
    }
    notifyListeners();
    return first;
  }

  Future<void> setAutoNarrate(bool v) async {
    await game.setAutoNarrate(v);
    notifyListeners();
  }

  bool isFavorite(String wordId) => game.favorites.contains(wordId);

  Future<void> toggleFavorite(String wordId) async {
    await game.toggleFavorite(wordId);
    notifyListeners();
  }

  /// Activa/desactiva el recordatorio diario. Devuelve false si no se
  /// pudo programar (permiso denegado o plataforma sin soporte).
  Future<bool> setReminder({required bool enabled, required int hour, required int minute}) async {
    var ok = true;
    if (enabled) {
      ok = await ReminderService.instance.schedule(hour, minute);
    } else {
      await ReminderService.instance.cancel();
    }
    await game.saveReminder(enabled: enabled && ok, hour: hour, minute: minute);
    notifyListeners();
    return ok;
  }

  int get completedLessonsCount =>
      lessonProgress.values.where((p) => p.completed).length;

  double get courseProgressRatio {
    final total = DemoContent.course.totalLessons;
    if (total == 0) return 0;
    return completedLessonsCount / total;
  }
}
