import 'package:flutter/cupertino.dart';
import 'package:intl/intl.dart';

import 'storage_service.dart';

/// Un logro desbloqueable.
class Achievement {
  final String id;
  final String title;
  final String description;
  final IconData icon;
  const Achievement(this.id, this.title, this.description, this.icon);
}

/// Foto del progreso del alumno que usan los logros para comprobarse.
class GameSnapshot {
  final int lessonsCompleted;
  final int streak;
  final int wordsUnlocked;
  final int totalXp;
  final bool perfectLesson;
  final Set<String> completedLevels; // niveles con al menos 1 clase hecha
  const GameSnapshot({
    required this.lessonsCompleted,
    required this.streak,
    required this.wordsUnlocked,
    required this.totalXp,
    required this.perfectLesson,
    required this.completedLevels,
  });
}

/// XP, nivel de usuario, logros y favoritos. Todo es local (sin servidor).
class GameService {
  final StorageService storage;
  GameService(this.storage);

  static final DateFormat _day = DateFormat('yyyy-MM-dd');

  Map<String, int> xpLog = {};
  Map<String, String> unlocked = {};
  Set<String> favorites = {};
  bool reminderEnabled = false;
  int reminderHour = 19;
  int reminderMinute = 0;
  bool autoNarrate = true;
  Set<String> dictDone = {};

  static const List<Achievement> all = [
    Achievement('first_lesson', 'Primer paso', 'Completa tu primera clase', CupertinoIcons.flag_fill),
    Achievement('lessons_10', 'Constante', 'Completa 10 clases', CupertinoIcons.book_fill),
    Achievement('lessons_50', 'Estudiante serio', 'Completa 50 clases', CupertinoIcons.bookmark_fill),
    Achievement('lessons_100', 'Imparable', 'Completa 100 clases', CupertinoIcons.rosette),
    Achievement('streak_3', 'En racha', '3 días seguidos', CupertinoIcons.flame_fill),
    Achievement('streak_7', 'Una semana', '7 días seguidos', CupertinoIcons.flame_fill),
    Achievement('streak_30', 'Un mes entero', '30 días seguidos', CupertinoIcons.flame_fill),
    Achievement('words_50', '50 palabras', 'Desbloquea 50 palabras', CupertinoIcons.rectangle_stack_fill),
    Achievement('words_200', '200 palabras', 'Desbloquea 200 palabras', CupertinoIcons.rectangle_stack_fill),
    Achievement('words_500', '500 palabras', 'Desbloquea 500 palabras', CupertinoIcons.rectangle_stack_fill),
    Achievement('words_1000', '1000 palabras', 'Desbloquea 1000 palabras', CupertinoIcons.rectangle_stack_fill),
    Achievement('perfect', 'Sin errores', 'Termina una clase con todo correcto', CupertinoIcons.checkmark_seal_fill),
    Achievement('xp_500', '500 XP', 'Suma 500 puntos de experiencia', CupertinoIcons.bolt_fill),
    Achievement('xp_2000', '2000 XP', 'Suma 2000 puntos de experiencia', CupertinoIcons.bolt_fill),
    Achievement('level_A1', 'Nivel A1', 'Primera clase A1', CupertinoIcons.star_fill),
    Achievement('level_A2', 'Nivel A2', 'Primera clase A2', CupertinoIcons.star_fill),
    Achievement('level_B1', 'Nivel B1', 'Primera clase B1', CupertinoIcons.star_fill),
    Achievement('level_B2', 'Nivel B2', 'Primera clase B2', CupertinoIcons.star_fill),
    Achievement('level_C1', 'Nivel C1', 'Primera clase C1', CupertinoIcons.star_fill),
    Achievement('level_C2', 'Nivel C2', 'Primera clase C2', CupertinoIcons.star_fill),
  ];

  Future<void> load() async {
    xpLog = (await storage.readXpLog()).map((k, v) => MapEntry(k, (v as num).toInt()));
    unlocked = (await storage.readAchievements()).map((k, v) => MapEntry(k, v.toString()));
    favorites = (await storage.readFavorites()).keys.toSet();
    final r = await storage.readReminder();
    reminderEnabled = r['enabled'] == true;
    reminderHour = (r['hour'] as num?)?.toInt() ?? 19;
    reminderMinute = (r['minute'] as num?)?.toInt() ?? 0;
    final pr = await storage.readPrefs();
    autoNarrate = pr['autoNarrate'] != false;
    dictDone = ((pr['dictDone'] as List?) ?? const []).map((e) => e.toString()).toSet();
  }

  // ------------------------------ XP ------------------------------

  int get totalXp => xpLog.values.fold(0, (a, b) => a + b);
  int get xpToday => xpLog[_day.format(DateTime.now())] ?? 0;

  /// XP de cada uno de los últimos 7 días (hace 6 días -> hoy).
  List<int> get xpLast7 => List.generate(7, (i) {
        final d = DateTime.now().subtract(Duration(days: 6 - i));
        return xpLog[_day.format(d)] ?? 0;
      });

  Future<void> addXp(int amount) async {
    if (amount <= 0) return;
    final key = _day.format(DateTime.now());
    xpLog[key] = (xpLog[key] ?? 0) + amount;
    await storage.writeXpLog(xpLog);
  }

  /// XP mínimo para ENTRAR en el nivel `n` (nivel 1 = 0 XP).
  static int xpForLevel(int n) => n <= 1 ? 0 : 60 * (n - 1) * (n - 1);

  static int levelFor(int xp) {
    var n = 1;
    while (xp >= xpForLevel(n + 1)) {
      n++;
    }
    return n;
  }

  /// Avance (0..1) dentro del nivel actual.
  static double levelProgress(int xp) {
    final n = levelFor(xp);
    final lo = xpForLevel(n);
    final hi = xpForLevel(n + 1);
    return ((xp - lo) / (hi - lo)).clamp(0.0, 1.0);
  }

  // ----------------------------- Logros -----------------------------

  /// Comprueba los logros y devuelve los NUEVOS (ya guardados).
  Future<List<Achievement>> check(GameSnapshot s) async {
    bool ok(String id) {
      switch (id) {
        case 'first_lesson': return s.lessonsCompleted >= 1;
        case 'lessons_10': return s.lessonsCompleted >= 10;
        case 'lessons_50': return s.lessonsCompleted >= 50;
        case 'lessons_100': return s.lessonsCompleted >= 100;
        case 'streak_3': return s.streak >= 3;
        case 'streak_7': return s.streak >= 7;
        case 'streak_30': return s.streak >= 30;
        case 'words_50': return s.wordsUnlocked >= 50;
        case 'words_200': return s.wordsUnlocked >= 200;
        case 'words_500': return s.wordsUnlocked >= 500;
        case 'words_1000': return s.wordsUnlocked >= 1000;
        case 'perfect': return s.perfectLesson;
        case 'xp_500': return s.totalXp >= 500;
        case 'xp_2000': return s.totalXp >= 2000;
        default:
          if (id.startsWith('level_')) return s.completedLevels.contains(id.substring(6));
          return false;
      }
    }

    final fresh = <Achievement>[];
    for (final a in all) {
      if (!unlocked.containsKey(a.id) && ok(a.id)) {
        unlocked[a.id] = _day.format(DateTime.now());
        fresh.add(a);
      }
    }
    if (fresh.isNotEmpty) await storage.writeAchievements(unlocked);
    return fresh;
  }

  // ---------------------------- Favoritos ----------------------------

  Future<void> toggleFavorite(String wordId) async {
    if (!favorites.add(wordId)) favorites.remove(wordId);
    await storage.writeFavorites({for (final id in favorites) id: 1});
  }

  Future<void> setAutoNarrate(bool v) async {
    autoNarrate = v;
    await _savePrefs();
  }

  Future<void> _savePrefs() =>
      storage.writePrefs({'autoNarrate': autoNarrate, 'dictDone': dictDone.toList()});

  /// Marca como completada la mini-clase de una palabra del diccionario.
  /// Devuelve true si es la primera vez (para dar XP).
  Future<bool> markDictDone(String id) async {
    if (!dictDone.add(id)) return false;
    await _savePrefs();
    await addXp(8);
    return true;
  }

  // ---------------------------- Recordatorio ----------------------------

  Future<void> saveReminder({required bool enabled, required int hour, required int minute}) async {
    reminderEnabled = enabled;
    reminderHour = hour;
    reminderMinute = minute;
    await storage.writeReminder({'enabled': enabled, 'hour': hour, 'minute': minute});
  }
}
