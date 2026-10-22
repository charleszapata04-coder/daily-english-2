import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/services.dart';

/// Reproduce los audios grabados de las lecciones (assets/audio/lessons/
/// <idLeccion>_<página>.mp3). Si un audio no existe, devuelve false y la
/// app usa la voz del sistema como respaldo.
class AudioService {
  AudioService._();
  static final AudioService instance = AudioService._();

  final AudioPlayer _player = AudioPlayer();
  Set<String>? _assets;
  int _gen = 0;

  Future<Set<String>> _load() async {
    final cached = _assets;
    if (cached != null) return cached;
    try {
      final manifest = await AssetManifest.loadFromAssetBundle(rootBundle);
      _assets = manifest.listAssets().toSet();
    } catch (_) {
      _assets = <String>{};
    }
    return _assets!;
  }

  Future<bool> has(String id) async =>
      (await _load()).contains('assets/audio/lessons/$id.mp3');

  /// Reproduce el audio `id`. Devuelve false si no existe (o falla).
  Future<bool> play(String id, {void Function()? onDone}) async {
    if (!await has(id)) return false;
    final mine = ++_gen;
    try {
      await _player.stop();
      final done = _player.onPlayerComplete.first;
      await _player.play(AssetSource('audio/lessons/$id.mp3'));
      // ignore: discarded_futures
      done.then((_) {
        if (mine == _gen) onDone?.call();
      });
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<void> stop() async {
    _gen++;
    try {
      await _player.stop();
    } catch (_) {}
  }
}
