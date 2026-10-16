import 'package:intl/intl.dart';

import '../models/lesson_progress.dart';
import '../models/review_record.dart';
import '../models/word_progress.dart';
import 'storage_service.dart';

/// Capa de progreso: traduce entre los modelos tipados y el JSON que
/// guarda StorageService. El resto de la app (AppState) trabaja siempre
/// con objetos tipados, nunca con mapas crudos.
class ProgressService {
  final StorageService storage;
  ProgressService(this.storage);

  static final DateFormat _dayFormat = DateFormat('yyyy-MM-dd');

  // ---------------------------- Lecciones ----------------------------

  Future<Map<String, LessonProgress>> loadLessonProgress() async {
    final raw = await storage.readAllLessonProgress();
    return raw.map(
      (id, json) => MapEntry(
        id,
        LessonProgress.fromJson(Map<String, dynamic>.from(json as Map)),
      ),
    );
  }

  Future<void> saveLessonProgress(LessonProgress progress) async {
    await storage.writeLessonProgress(progress.lessonId, progress.toJson());
    await storage.incrementActivity(_dayFormat.format(DateTime.now()));
  }

  // --------------------------- Vocabulario ---------------------------

  Future<Map<String, WordProgress>> loadWordProgress() async {
    final raw = await storage.readAllWordProgress();
    return raw.map(
      (id, json) => MapEntry(
        id,
        WordProgress.fromJson(Map<String, dynamic>.from(json as Map)),
      ),
    );
  }

  Future<void> saveWordProgress(WordProgress progress) async {
    await storage.writeWordProgress(progress.wordId, progress.toJson());
  }

  /// Desbloquea varias tarjetas nuevas a la vez (todas las palabras de
  /// una clase que se acaba de volver accesible), en una sola escritura.
  Future<void> saveWordProgressBatch(List<WordProgress> entries) async {
    await storage.writeWordProgressBatch({
      for (final e in entries) e.wordId: e.toJson(),
    });
  }

  Future<void> recordReview(ReviewRecord record) async {
    await storage.appendReviewRecord(record.toJson());
    await storage.incrementActivity(_dayFormat.format(DateTime.now()));
  }

  Future<List<ReviewRecord>> loadReviewHistory() async {
    final raw = await storage.readReviewHistory();
    return raw
        .map((e) => ReviewRecord.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
  }

  // ---------------------------- Actividad ----------------------------

  /// Devuelve el número de acciones (lecciones/repasos) por cada uno de
  /// los últimos 7 días, en orden cronológico (hace 6 días -> hoy).
  Future<Map<String, int>> loadMistakes() async {
    final raw = await storage.readMistakes();
    return raw.map((k, v) => MapEntry(k, (v as num).toInt()));
  }

  Future<void> saveMistakes(Map<String, int> mistakes) =>
      storage.writeMistakes(mistakes);

  /// Acciones por día de los últimos [days] días (hace days-1 -> hoy).
  Future<List<int>> activityLastDays(int days) async {
    final log = await storage.readActivityLog();
    final now = DateTime.now();
    return List.generate(days, (i) {
      final day = now.subtract(Duration(days: days - 1 - i));
      return (log[_dayFormat.format(day)] as int?) ?? 0;
    });
  }

  Future<List<int>> last7DaysActivity() async {
    final log = await storage.readActivityLog();
    final now = DateTime.now();
    return List.generate(7, (i) {
      final day = now.subtract(Duration(days: 6 - i));
      final key = _dayFormat.format(day);
      return (log[key] as int?) ?? 0;
    });
  }
}
