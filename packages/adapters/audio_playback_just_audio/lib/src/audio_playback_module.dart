import 'package:core_audio/core_audio.dart';
import 'package:core_di/core_di.dart';

import 'audio_backend.dart';
import 'just_audio_playback.dart';

/// Registra [AudioPlayback] sobre `just_audio`. Quien compone la app solo lo
/// elige; nadie más ve `just_audio`.
///
/// Cada vez que se pide da un reproductor nuevo: quien lo pide lo libera con
/// `dispose()`.
class AudioPlaybackModule implements DependencyModule {
  const AudioPlaybackModule({AudioBackend Function()? backend}) : _backend = backend;

  final AudioBackend Function()? _backend;

  @override
  Future<void> register(ServiceLocator services) async {
    final AudioBackend Function()? backend = _backend;
    services.registerFactory<AudioPlayback>(
      () => JustAudioPlayback(backend: backend == null ? null : backend()),
    );
  }
}
