import 'dart:async';

import 'package:core_audio/core_audio.dart';

import 'audio_backend.dart';

/// [AudioPlayback] sobre `just_audio`. Los fundidos suben o bajan el volumen
/// en [fadeSteps] pasos repartidos en la duración pedida.
///
/// Pasa `audioPlaybackContract`.
class JustAudioPlayback implements AudioPlayback {
  JustAudioPlayback({AudioBackend? backend, this.fadeSteps = 20}) : _backend = backend ?? JustAudioBackend();

  final AudioBackend _backend;

  /// En cuántos pasos se hace un fundido.
  final int fadeSteps;

  final StreamController<PlaybackState> _changes = StreamController<PlaybackState>.broadcast();
  PlaybackState _state = PlaybackState.idle;

  /// Cuenta las operaciones: un fundido se corta si empieza otra.
  int _generation = 0;
  bool _disposed = false;

  void _checkOpen() {
    if (_disposed) {
      throw StateError('El reproductor ya se liberó');
    }
  }

  @override
  PlaybackState get state => _state;

  @override
  Stream<PlaybackState> watchState() {
    if (_disposed) {
      return const Stream<PlaybackState>.empty();
    }
    StreamSubscription<PlaybackState>? subscription;
    late final StreamController<PlaybackState> controller;
    controller = StreamController<PlaybackState>(
      onListen: () {
        controller.add(_state);
        subscription = _changes.stream.listen(controller.add, onDone: controller.close);
      },
      // No devuelve el futuro de cancel(): `first` lo esperaría.
      onCancel: () {
        unawaited(subscription?.cancel());
      },
    );
    return controller.stream;
  }

  @override
  Future<void> play(AudioTrack track, {double volume = 1, bool loop = true, Duration fadeIn = Duration.zero}) async {
    _checkOpen();
    AudioValidation.volume(volume);
    AudioValidation.fade(fadeIn, 'fadeIn');
    final int generation = ++_generation;
    await _backend.stop();
    try {
      await _backend.load(track.asset);
    } on Object catch (error) {
      _set(PlaybackState(volume: _state.volume, loop: _state.loop));
      throw AudioPlaybackException(track, error);
    }
    await _backend.setLoop(loop);
    await _backend.setVolume(fadeIn == Duration.zero ? volume : 0);
    await _backend.play();
    _set(PlaybackState(track: track, volume: volume, loop: loop));
    await _fade(from: 0, to: volume, duration: fadeIn, generation: generation);
  }

  @override
  Future<void> setVolume(double volume, {Duration fade = Duration.zero}) async {
    _checkOpen();
    AudioValidation.volume(volume);
    AudioValidation.fade(fade, 'fade');
    final int generation = ++_generation;
    final double from = _state.volume;
    _set(PlaybackState(track: _state.track, volume: volume, loop: _state.loop));
    if (_state.isPlaying) {
      await _fade(from: from, to: volume, duration: fade, generation: generation);
    }
  }

  @override
  Future<void> stop({Duration fadeOut = Duration.zero}) async {
    _checkOpen();
    AudioValidation.fade(fadeOut, 'fadeOut');
    final int generation = ++_generation;
    if (_state.isPlaying) {
      await _fade(from: _state.volume, to: 0, duration: fadeOut, generation: generation);
      if (generation != _generation) {
        return;
      }
      await _backend.stop();
      await _backend.setVolume(_state.volume);
    }
    _set(PlaybackState(volume: _state.volume, loop: _state.loop));
  }

  @override
  Future<void> dispose() async {
    if (_disposed) {
      return;
    }
    _disposed = true;
    _generation++;
    await _backend.dispose();
    await _changes.close();
  }

  Future<void> _fade({
    required double from,
    required double to,
    required Duration duration,
    required int generation,
  }) async {
    if (duration == Duration.zero) {
      await _backend.setVolume(to);
      return;
    }
    final Duration step = duration ~/ fadeSteps;
    for (int i = 1; i <= fadeSteps; i++) {
      await Future<void>.delayed(step);
      if (generation != _generation) {
        return;
      }
      await _backend.setVolume(from + (to - from) * i / fadeSteps);
    }
  }

  void _set(PlaybackState state) {
    if (state == _state) {
      return;
    }
    _state = state;
    if (!_changes.isClosed) {
      _changes.add(state);
    }
  }
}
