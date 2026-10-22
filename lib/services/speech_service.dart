import 'package:flutter_tts/flutter_tts.dart';

/// Pronunciación con la voz del sistema (flutter_tts). Funciona sin
/// internet cuando el teléfono tiene descargada la voz en inglés.
class SpeechService {
  SpeechService._();
  static final SpeechService instance = SpeechService._();

  final FlutterTts _tts = FlutterTts();
  bool _ready = false;
  int _gen = 0; // cada reproducción nueva (o stop) invalida la anterior

  Future<void> _init() async {
    if (_ready) return;
    try {
      await _tts.setLanguage('en-US');
      await _tts.setSpeechRate(0.45);
      await _tts.setPitch(1.0);
      await _tts.awaitSpeakCompletion(true);
    } catch (_) {}
    _ready = true;
  }

  /// Prepara el motor de voz (sin hablar) para que la primera frase salga rápido.
  Future<void> warmUp() => _init();

  /// Lee `text` en inglés. `slow` baja la velocidad para practicar.
  Future<void> speak(String text, {bool slow = false}) async {
    try {
      _gen++;
      await _init();
      await _tts.stop();
      await _tts.setLanguage('en-US');
      await _tts.setSpeechRate(slow ? 0.28 : 0.45);
      await _tts.speak(text.replaceAll('*', ''));
    } catch (_) {}
  }

  /// Lee varios tramos seguidos, cada uno con su idioma ("es" / "en").
  /// Un `speak` o `stop` posterior cancela la lectura en curso.
  Future<void> speakSegments(
    List<(String, String)> segments, {
    bool slow = false,
    void Function()? onDone,
  }) async {
    final mine = ++_gen;
    try {
      await _init();
      await _tts.stop();
      for (final (lang, text) in segments) {
        if (mine != _gen) return;
        final clean = text.replaceAll('*', '').trim();
        if (clean.isEmpty) continue;
        await _tts.setLanguage(lang == 'es' ? 'es-ES' : 'en-US');
        await _tts.setSpeechRate(lang == 'es' ? 0.5 : (slow ? 0.3 : 0.42));
        await _tts.speak(clean);
      }
      if (mine == _gen) onDone?.call();
    } catch (_) {}
  }

  Future<void> stop() async {
    _gen++;
    try {
      await _tts.stop();
    } catch (_) {}
  }
}
