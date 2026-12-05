import 'dart:async';

import 'package:just_audio/just_audio.dart';

/// Lo que el adaptador usa de `just_audio`, detrás de una interfaz para poder
/// probarlo sin dispositivo.
abstract interface class AudioBackend {
  /// Carga el asset de Flutter [asset]. Lanza si no se puede.
  Future<void> load(String asset);

  Future<void> setLoop(bool loop);

  Future<void> setVolume(double volume);

  /// Empieza a sonar (no espera a que termine).
  Future<void> play();

  Future<void> stop();

  Future<void> dispose();
}

/// [AudioBackend] sobre un `AudioPlayer` de `just_audio`.
class JustAudioBackend implements AudioBackend {
  JustAudioBackend() : _player = AudioPlayer();

  final AudioPlayer _player;

  @override
  Future<void> load(String asset) async {
    await _player.setAsset(asset);
  }

  @override
  Future<void> setLoop(bool loop) => _player.setLoopMode(loop ? LoopMode.one : LoopMode.off);

  @override
  Future<void> setVolume(double volume) => _player.setVolume(volume);

  @override
  Future<void> play() async {
    // `play` de just_audio se completa al terminar el sonido: no se espera.
    unawaited(_player.play());
  }

  @override
  Future<void> stop() => _player.stop();

  @override
  Future<void> dispose() => _player.dispose();
}
