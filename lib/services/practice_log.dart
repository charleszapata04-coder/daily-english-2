import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'feedback_service.dart';

/// Registro de práctica de las funciones nuevas (lectura, escucha,
/// producción, pronunciación, evaluaciones y errores recurrentes).
///
/// Guarda en SharedPreferences, en claves propias (no toca los datos de
/// progreso existentes, así no hay riesgo de migración). Cada escritura
/// se guarda al momento; los volúmenes son pequeños (listas con tope).
///
/// Habilidades usadas en [recordEvent]: vocabulary, grammar, reading,
/// listening, writing, pronunciation.
class PracticeLog extends ChangeNotifier {
  PracticeLog._();
  static final PracticeLog instance = PracticeLog._();

  @visibleForTesting
  PracticeLog.forTest();

  static const _kEvents = 'pl_events_v1';
  static const _kErrors = 'pl_errors_v1';
  static const _kPassages = 'pl_passages_v1';
  static const _kTests = 'pl_tests_v1';
  static int maxEvents = 2000; // variable solo para poder probar el tope
  static const maxErrors = 300;

  bool _loaded = false;
  List<Map<String, dynamic>> _events = [];
  List<Map<String, dynamic>> _errors = [];
  Map<String, dynamic> _passages = {};
  List<Map<String, dynamic>> _tests = [];

  List<Map<String, dynamic>> _list(String? raw) {
    if (raw == null || raw.isEmpty) return [];
    try {
      return (jsonDecode(raw) as List)
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> load() async {
    if (_loaded) return;
    final prefs = await SharedPreferences.getInstance();
    _events = _list(prefs.getString(_kEvents));
    _errors = _list(prefs.getString(_kErrors));
    _tests = _list(prefs.getString(_kTests));
    try {
      final raw = prefs.getString(_kPassages);
      _passages = raw == null
          ? {}
          : Map<String, dynamic>.from(jsonDecode(raw) as Map);
    } catch (_) {
      _passages = {};
    }
    _loaded = true;
    notifyListeners();
  }

  Future<void> _save() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kEvents, jsonEncode(_events));
    await prefs.setString(_kErrors, jsonEncode(_errors));
    await prefs.setString(_kPassages, jsonEncode(_passages));
    await prefs.setString(_kTests, jsonEncode(_tests));
  }

  // ------------------------------ Eventos ------------------------------

  Future<void> recordEvent(String skill, bool ok,
      {String ref = '', DateTime? at}) async {
    await load();
    _events.add({
      't': (at ?? DateTime.now()).toIso8601String(),
      's': skill,
      'ok': ok,
      'r': ref,
    });
    if (_events.length > maxEvents) {
      _events.removeRange(0, _events.length - maxEvents);
    }
    await _save();
    notifyListeners();
  }

  /// Exactitud de una habilidad sobre sus últimos [window] intentos.
  /// Devuelve null si hay menos de [minEvents] (datos insuficientes: no
  /// se muestra un porcentaje que no significa nada).
  double? accuracy(String skill, {int window = 50, int minEvents = 5}) {
    final ev = _events.where((e) => e['s'] == skill).toList();
    if (ev.length < minEvents) return null;
    final last = ev.length > window ? ev.sublist(ev.length - window) : ev;
    return last.where((e) => e['ok'] == true).length / last.length;
  }

  int eventCount(String skill) => _events.where((e) => e['s'] == skill).length;

  // ------------------------------ Errores ------------------------------

  /// Anota un error. [ref] identifica el ejercicio: "lessonId|exerciseId".
  Future<void> recordError(String ref, ErrorType type, {DateTime? at}) async {
    await load();
    _errors.removeWhere((e) => e['ref'] == ref);
    _errors.add({
      'ref': ref,
      'type': type.name,
      't': (at ?? DateTime.now()).toIso8601String(),
    });
    if (_errors.length > maxErrors) {
      _errors.removeRange(0, _errors.length - maxErrors);
    }
    await _save();
    notifyListeners();
  }

  /// El alumno acertó de nuevo un ejercicio: deja de estar pendiente.
  Future<void> clearError(String ref) async {
    await load();
    final before = _errors.length;
    _errors.removeWhere((e) => e['ref'] == ref);
    if (_errors.length != before) {
      await _save();
      notifyListeners();
    }
  }

  /// Referencias pendientes de practicar (las más recientes primero).
  List<String> pendingErrorRefs() =>
      _errors.reversed.map((e) => e['ref'] as String).toList();

  /// Cuántos errores pendientes hay de cada tipo.
  Map<ErrorType, int> errorCounts() {
    final out = <ErrorType, int>{};
    for (final e in _errors) {
      final t = ErrorType.values.firstWhere(
        (v) => v.name == e['type'],
        orElse: () => ErrorType.unclassified,
      );
      out[t] = (out[t] ?? 0) + 1;
    }
    return out;
  }

  // ------------------------- Lecturas y escucha -------------------------

  Future<void> recordPassage(String id, String mode, int correct, int total,
      {DateTime? at}) async {
    await load();
    _passages['$id|$mode'] = {
      'c': correct,
      'n': total,
      't': (at ?? DateTime.now()).toIso8601String(),
    };
    await recordEvent(mode == 'listen' ? 'listening' : 'reading',
        correct * 2 >= total,
        ref: id, at: at);
  }

  /// Último resultado de una lectura ("read") o escucha ("listen"), si hay.
  ({int correct, int total})? passageResult(String id, String mode) {
    final r = _passages['$id|$mode'];
    if (r is! Map) return null;
    return (correct: r['c'] as int, total: r['n'] as int);
  }

  // ------------------------------ Pruebas ------------------------------

  /// Guarda el resultado de una prueba. [kind]: "unit" o "delayed".
  Future<void> recordTest(String kind, String ref, int correct, int total,
      {DateTime? at}) async {
    await load();
    _tests.add({
      'k': kind,
      'r': ref,
      'c': correct,
      'n': total,
      't': (at ?? DateTime.now()).toIso8601String(),
    });
    if (_tests.length > 200) _tests.removeRange(0, _tests.length - 200);
    await _save();
    notifyListeners();
  }

  /// Mejor resultado (0..1) de la prueba de una unidad, o null.
  double? bestUnitScore(String unitId) {
    final s = _tests
        .where((t) => t['k'] == 'unit' && t['r'] == unitId)
        .map((t) => (t['c'] as int) / (t['n'] as int))
        .toList();
    if (s.isEmpty) return null;
    return s.reduce((a, b) => a > b ? a : b);
  }

  DateTime? lastTestAt(String kind) {
    final t = _tests.where((t) => t['k'] == kind).toList();
    if (t.isEmpty) return null;
    return DateTime.tryParse(t.last['t'] as String);
  }

  List<Map<String, dynamic>> testsOfKind(String kind) =>
      _tests.where((t) => t['k'] == kind).toList();

  @visibleForTesting
  void resetForTest() {
    _loaded = false;
    _events = [];
    _errors = [];
    _passages = {};
    _tests = [];
  }
}
