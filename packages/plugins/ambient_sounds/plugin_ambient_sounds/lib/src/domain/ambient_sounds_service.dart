import 'dart:async';

import 'package:alarm_contract/alarm_contract.dart';
import 'package:ambient_sounds_domain/ambient_sounds_domain.dart';
import 'package:core_audio/core_audio.dart';
import 'package:core_events/core_events.dart';
import 'package:core_utils/core_utils.dart';
import 'package:equatable/equatable.dart';

import 'ambient_sound.dart';

/// Lo que ven las pantallas y el reloj: la sesión, las preferencias y la hora
/// a la que se calculó (para lo que falta al apagado).
class AmbientSoundsSnapshot extends Equatable {
  const AmbientSoundsSnapshot({
    required this.session,
    required this.preferences,
    required this.now,
  });

  final SoundSession session;
  final SoundPreferences preferences;

  /// En UTC.
  final DateTime now;

  @override
  List<Object?> get props => <Object?>[session, preferences, now];
}

/// Los casos de uso de los sonidos: poner uno, pausar, seguir, reintentar,
/// parar, cambiar el volumen y el apagado, y apagar a su hora con la bajada
/// del último minuto.
///
/// [tick] comprueba el apagado: el plugin lo llama cada pocos segundos (los
/// tests, a mano). Cuando suena una alarma ([AlarmRang]) el sonido se para.
class AmbientSoundsService {
  AmbientSoundsService({
    required AudioPlayback playback,
    required SoundPreferencesRepository repository,
    required Clock clock,
    List<AmbientSound> catalog = AmbientSoundCatalog.standard,
    EventBus? events,
  }) : _playback = playback,
       _repository = repository,
       _clock = clock,
       _catalog = catalog,
       _events = events;

  /// Al empezar o seguir, sube en este tiempo.
  static const Duration fadeIn = Duration(seconds: 2);

  /// Al pausar o parar a mano, baja en este tiempo.
  static const Duration fadeOut = Duration(milliseconds: 600);

  final AudioPlayback _playback;
  final SoundPreferencesRepository _repository;
  final Clock _clock;
  final List<AmbientSound> _catalog;
  final EventBus? _events;
  final StreamController<AmbientSoundsSnapshot> _changes =
      StreamController<AmbientSoundsSnapshot>.broadcast();
  StreamSubscription<AlarmRang>? _alarms;

  SoundSession _session = const SoundSession.stopped();
  SoundPreferences _preferences = SoundPreferences();

  /// Ya empezó la bajada del último minuto.
  bool _fading = false;

  List<AmbientSound> get catalog => _catalog;

  AmbientSoundsSnapshot get current => AmbientSoundsSnapshot(
    session: _session,
    preferences: _preferences,
    now: _clock.nowUtc(),
  );

  /// Cada cambio, con la hora en que ocurre.
  Stream<AmbientSoundsSnapshot> get changes => _changes.stream;

  /// El sonido con [id], o `null` si no está en el catálogo.
  AmbientSound? soundOf(String? id) {
    for (final AmbientSound sound in _catalog) {
      if (sound.id == id) {
        return sound;
      }
    }
    return null;
  }

  /// Lee las preferencias y empieza a escuchar las alarmas.
  Future<void> start() async {
    _preferences = await _repository.get();
    _alarms = _events?.on<AlarmRang>().listen(
      (AlarmRang event) => unawaited(stop()),
    );
    _emit();
  }

  /// Pone [soundId] con el volumen y el apagado guardados.
  Future<void> play(String soundId) async {
    _session = _session.start(soundId, _preferences.timer, _clock.nowUtc());
    _preferences = _preferences.copyWith(lastSoundId: soundId);
    _emit();
    await _repository.save(_preferences);
    await _startPlayer(soundId);
  }

  /// Pausa lo que suena o sigue con lo que está en pausa.
  Future<void> togglePause() async {
    switch (_session.status) {
      case SoundSessionStatus.playing:
        _session = _session.pause(_clock.nowUtc());
        _emit();
        await _stopPlayer();
      case SoundSessionStatus.paused:
        _session = _session.resume(_clock.nowUtc());
        _emit();
        await _startPlayer(_session.soundId!);
      case SoundSessionStatus.stopped:
      case SoundSessionStatus.failed:
        break;
    }
  }

  /// Vuelve a probar el sonido que falló.
  Future<void> retry() async {
    final String? soundId = _session.soundId;
    if (_session.status == SoundSessionStatus.failed && soundId != null) {
      await play(soundId);
    }
  }

  /// Para del todo.
  Future<void> stop() async {
    if (_session.status == SoundSessionStatus.stopped) {
      return;
    }
    _session = _session.stop();
    _emit();
    await _stopPlayer();
  }

  /// Sube o baja un paso el volumen y lo guarda.
  Future<void> changeVolume({required bool up}) async {
    final SoundVolume volume = up
        ? _preferences.volume.increased()
        : _preferences.volume.decreased();
    if (volume == _preferences.volume) {
      return;
    }
    _preferences = _preferences.copyWith(volume: volume);
    _emit();
    await _repository.save(_preferences);
    if (_session.isPlaying && !_fading) {
      await _playback.setVolume(volume.level);
    }
  }

  /// Cambia el apagado, contado desde ahora, y lo guarda.
  Future<void> setTimer(SleepTimerOption timer) async {
    _preferences = _preferences.copyWith(timer: timer);
    _session = _session.withTimer(timer, _clock.nowUtc());
    final bool wasFading = _fading;
    _fading = false;
    _emit();
    await _repository.save(_preferences);
    if (wasFading && _session.isPlaying) {
      await _startPlayer(_session.soundId!);
    }
  }

  /// Comprueba el apagado: en el último minuto empieza a bajar y, a la hora,
  /// para. Emite siempre, para que lo que falta se vea al día.
  Future<void> tick() async {
    final DateTime now = _clock.nowUtc();
    final Duration? left = _session.remainingAt(now);
    if (_session.isPlaying &&
        left != null &&
        left <= SleepTimer.fadeOut &&
        !_fading) {
      _fading = true;
      final SoundSession fading = _session;
      _emit();
      await _playback.stop(fadeOut: left);
      if (_session == fading) {
        _session = _session.stop();
        _fading = false;
      }
    }
    _emit();
  }

  Future<void> _startPlayer(String soundId) async {
    _fading = false;
    final AmbientSound? sound = soundOf(soundId);
    try {
      if (sound == null) {
        throw AudioPlaybackException(AudioTrack(id: soundId, asset: ''));
      }
      await _playback.play(
        sound.track,
        volume: _preferences.volume.level,
        fadeIn: fadeIn,
      );
    } on AudioPlaybackException {
      _session = _session.fail(soundId);
      _emit();
    }
  }

  Future<void> _stopPlayer() async {
    _fading = false;
    await _playback.stop(fadeOut: fadeOut);
  }

  void _emit() {
    if (!_changes.isClosed) {
      _changes.add(current);
    }
  }

  Future<void> dispose() async {
    unawaited(_alarms?.cancel());
    await _changes.close();
    await _playback.dispose();
  }
}
