import 'dart:async';
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

/// Capa de persistencia local, única puerta de entrada a
/// SharedPreferences para el resto de la app.
///
/// Decisión de arquitectura: en esta primera fase TODO se guarda como
/// JSON en SharedPreferences (clave -> string), en vez de usar SQLite.
/// Es una solución más simple y suficiente para el volumen de datos de
/// esta fase (un estudiante, un curso de demostración). El encargo
/// permitía elegir ("puedes utilizar... SQLite"); si el contenido crece
/// (varios cursos completos, sincronización remota), esta clase es el
/// único punto que habría que migrar a SQLite — el resto de la app solo
/// conoce esta interfaz, nunca el mecanismo de almacenamiento.
///
/// No se guarda ninguna contraseña ni dato sensible aquí: el perfil es
/// solo un apodo local, sin autenticación real (ver models/user_profile.dart).
class StorageService {
  static const _kProfile = 'profile';
  static const _kLessonProgress = 'lesson_progress'; // Map<lessonId, json>
  // 'word_progress_v2': esquema nuevo (FSRS real, con clase de origen y
  // fecha de desbloqueo). La clave anterior 'word_states' (SM-2
  // provisional) queda sin usar a propósito: no hay usuarios reales
  // todavía, así que no migramos datos viejos en vez de arrastrar un
  // esquema incompatible.
  static const _kWordProgress = 'word_progress_v2'; // Map<wordId, json>
  static const _kReviewHistory = 'review_history'; // List<json>
  static const _kStreak = 'streak';
  static const _kLastStudyDate = 'last_study_date';
  static const _kActivityLog = 'activity_log'; // Map<yyyy-mm-dd, lessonCount>
  static const _kMistakes = 'mistakes'; // Map<wordId, fallos pendientes>
  static const _kXpLog = 'xp_log'; // Map<yyyy-mm-dd, xp>
  static const _kAchievements = 'achievements'; // Map<id, yyyy-mm-dd>
  static const _kFavorites = 'favorites'; // Map<wordId, 1>
  static const _kReminder = 'reminder'; // {enabled, hour, minute}
  static const _kPrefs = 'prefs'; // {autoNarrate}

  SharedPreferences? _prefs;

  Future<SharedPreferences> get _instance async {
    return _prefs ??= await SharedPreferences.getInstance();
  }

  // ---- Lectura/escritura genérica de un mapa de objetos JSON por id ----

  // Caché en memoria: cada clave se lee y se decodifica UNA vez; las
  // escrituras actualizan la caché al instante y se guardan en disco
  // agrupadas (300 ms) para no reescribir miles de palabras en cada repaso.
  final Map<String, Object> _cache = {};
  final Set<String> _dirty = {};
  Timer? _timer;

  void _markDirty(String key) {
    _dirty.add(key);
    _timer?.cancel();
    _timer = Timer(const Duration(milliseconds: 300), flush);
  }

  /// Guarda en disco lo pendiente (se llama también al pasar a segundo plano).
  Future<void> flush() async {
    _timer?.cancel();
    if (_dirty.isEmpty) return;
    final prefs = await _instance;
    final keys = _dirty.toList();
    _dirty.clear();
    for (final k in keys) {
      final v = _cache[k];
      if (v != null) await prefs.setString(k, jsonEncode(v));
    }
  }

  Future<Map<String, dynamic>> _readMap(String key) async {
    final hit = _cache[key];
    if (hit is Map<String, dynamic>) return hit;
    final prefs = await _instance;
    final raw = prefs.getString(key);
    Map<String, dynamic> out = {};
    if (raw != null && raw.isNotEmpty) {
      try {
        out = jsonDecode(raw) as Map<String, dynamic>;
      } catch (_) {
        out = {};
      }
    }
    _cache[key] = out;
    return out;
  }

  Future<void> _writeMap(String key, Map<String, dynamic> value) async {
    _cache[key] = value;
    _markDirty(key);
  }

  // ---------------------------- Perfil ----------------------------

  Future<Map<String, dynamic>?> readProfile() async {
    final prefs = await _instance;
    final raw = prefs.getString(_kProfile);
    if (raw == null) return null;
    return jsonDecode(raw) as Map<String, dynamic>;
  }

  Future<void> writeProfile(Map<String, dynamic> json) async {
    final prefs = await _instance;
    await prefs.setString(_kProfile, jsonEncode(json));
  }

  // ------------------------ Progreso de lecciones ------------------------

  Future<Map<String, dynamic>> readAllLessonProgress() =>
      _readMap(_kLessonProgress);

  Future<void> writeLessonProgress(String lessonId, Map<String, dynamic> json) async {
    final all = await readAllLessonProgress();
    all[lessonId] = json;
    await _writeMap(_kLessonProgress, all);
  }

  // ------------------------ Progreso de palabras ------------------------

  Future<Map<String, dynamic>> readAllWordProgress() => _readMap(_kWordProgress);

  Future<void> writeWordProgress(String wordId, Map<String, dynamic> json) async {
    final all = await readAllWordProgress();
    all[wordId] = json;
    await _writeMap(_kWordProgress, all);
  }

  /// Escribe varias tarjetas en una sola operación (se usa al desbloquear
  /// todas las palabras de una clase a la vez: evita leer/escribir el
  /// mapa completo una vez por palabra).
  Future<void> writeWordProgressBatch(Map<String, Map<String, dynamic>> entries) async {
    if (entries.isEmpty) return;
    final all = await readAllWordProgress();
    all.addAll(entries);
    await _writeMap(_kWordProgress, all);
  }

  // ------------------------ Historial de repasos ------------------------

  static const int _maxHistory = 3000;

  Future<List<dynamic>> readReviewHistory() async {
    final hit = _cache[_kReviewHistory];
    if (hit is List<dynamic>) return hit;
    final prefs = await _instance;
    final raw = prefs.getString(_kReviewHistory);
    List<dynamic> out = [];
    if (raw != null && raw.isNotEmpty) {
      try {
        out = jsonDecode(raw) as List<dynamic>;
      } catch (_) {
        out = [];
      }
    }
    _cache[_kReviewHistory] = out;
    return out;
  }

  Future<void> appendReviewRecord(Map<String, dynamic> json) async {
    final history = await readReviewHistory();
    history.add(json);
    if (history.length > _maxHistory) history.removeRange(0, history.length - _maxHistory);
    _markDirty(_kReviewHistory);
  }

  // ------------------------ Racha y actividad ------------------------

  Future<int> readStreak() async {
    final prefs = await _instance;
    return prefs.getInt(_kStreak) ?? 0;
  }

  Future<void> writeStreak(int value) async {
    final prefs = await _instance;
    await prefs.setInt(_kStreak, value);
  }

  Future<DateTime?> readLastStudyDate() async {
    final prefs = await _instance;
    final raw = prefs.getString(_kLastStudyDate);
    if (raw == null) return null;
    return DateTime.tryParse(raw);
  }

  Future<void> writeLastStudyDate(DateTime date) async {
    final prefs = await _instance;
    await prefs.setString(_kLastStudyDate, date.toIso8601String());
  }

  /// Registro de actividad por día (yyyy-MM-dd -> número de acciones),
  /// usado por la pantalla de progreso para "actividad de los últimos 7 días".
  Future<Map<String, dynamic>> readActivityLog() => _readMap(_kActivityLog);

  Future<void> incrementActivity(String yyyyMMdd) async {
    final log = await readActivityLog();
    log[yyyyMMdd] = ((log[yyyyMMdd] as int?) ?? 0) + 1;
    await _writeMap(_kActivityLog, log);
  }

  // ------------------------ Palabras falladas ------------------------

  Future<Map<String, dynamic>> readMistakes() => _readMap(_kMistakes);

  Future<void> writeMistakes(Map<String, dynamic> value) =>
      _writeMap(_kMistakes, value);

  Future<Map<String, dynamic>> readXpLog() => _readMap(_kXpLog);
  Future<void> writeXpLog(Map<String, dynamic> v) => _writeMap(_kXpLog, v);
  Future<Map<String, dynamic>> readAchievements() => _readMap(_kAchievements);
  Future<void> writeAchievements(Map<String, dynamic> v) => _writeMap(_kAchievements, v);
  Future<Map<String, dynamic>> readFavorites() => _readMap(_kFavorites);
  Future<void> writeFavorites(Map<String, dynamic> v) => _writeMap(_kFavorites, v);
  Future<Map<String, dynamic>> readReminder() => _readMap(_kReminder);
  Future<void> writeReminder(Map<String, dynamic> v) => _writeMap(_kReminder, v);

  Future<Map<String, dynamic>> readPrefs() => _readMap(_kPrefs);
  Future<void> writePrefs(Map<String, dynamic> v) => _writeMap(_kPrefs, v);

  static const _backupKeys = [
    _kPrefs,
    _kXpLog,
    _kAchievements,
    _kFavorites,
    _kReminder,
    _kProfile,
    _kLessonProgress,
    _kWordProgress,
    _kReviewHistory,
    _kStreak,
    _kLastStudyDate,
    _kActivityLog,
    _kMistakes,
  ];

  /// Copia de TODOS los datos de la app (solo las claves conocidas) como
  /// un mapa clave -> valor (string o entero), listo para convertir a JSON.
  Future<Map<String, dynamic>> exportAll() async {
    await flush();
    final prefs = await _instance;
    final out = <String, dynamic>{};
    for (final key in _backupKeys) {
      final value = prefs.get(key);
      if (value is String || value is int) out[key] = value;
    }
    return out;
  }

  /// Reemplaza los datos locales por los de una copia. Solo se aceptan las
  /// claves conocidas, con string o entero; cualquier otra cosa se ignora.
  Future<void> importAll(Map<String, dynamic> data) async {
    _timer?.cancel();
    _dirty.clear();
    _cache.clear();
    final prefs = await _instance;
    for (final key in _backupKeys) {
      await prefs.remove(key);
      final value = data[key];
      if (value is String) await prefs.setString(key, value);
      if (value is int) await prefs.setInt(key, value);
    }
  }

  /// Borra todos los datos locales (útil para pruebas manuales / reinicio).
  Future<void> clearAll() async {
    _timer?.cancel();
    _dirty.clear();
    _cache.clear();
    final prefs = await _instance;
    await prefs.clear();
  }
}
