import 'package:equatable/equatable.dart';

import 'sleep_timer.dart';

/// En qué está el sonido.
enum SoundSessionStatus {
  /// Nada suena (04.1).
  stopped,

  /// Suena (04.2).
  playing,

  /// En pausa: conserva el sonido y lo que le quedaba al apagado.
  paused,

  /// No se pudo reproducir (04.5).
  failed,
}

/// La sesión de sonido: qué suena, en qué estado y cuándo se apaga. Las horas
/// van en UTC.
///
/// Las transiciones que no aplican al estado actual devuelven la misma
/// sesión (pausar lo que no suena no hace nada).
class SoundSession extends Equatable {
  const SoundSession.stopped()
      : status = SoundSessionStatus.stopped,
        soundId = null,
        endsAt = null,
        remaining = null;

  const SoundSession._({required this.status, required this.soundId, this.endsAt, this.remaining});

  final SoundSessionStatus status;

  /// El sonido de la sesión; `null` solo parada.
  final String? soundId;

  /// Sonando: la hora de apagado, o `null` si no se apaga.
  final DateTime? endsAt;

  /// En pausa: lo que le quedaba al apagado, o `null` si no se apaga.
  final Duration? remaining;

  bool get isPlaying => status == SoundSessionStatus.playing;

  /// Empieza [soundId] en [now] con el apagado [timer].
  SoundSession start(String soundId, SleepTimerOption timer, DateTime now) => SoundSession._(
        status: SoundSessionStatus.playing,
        soundId: soundId,
        endsAt: SleepTimer.endsAt(timer, now),
      );

  /// Pausa en [now] y guarda lo que le quedaba al apagado.
  SoundSession pause(DateTime now) {
    if (!isPlaying) {
      return this;
    }
    return SoundSession._(status: SoundSessionStatus.paused, soundId: soundId, remaining: remainingAt(now));
  }

  /// Sigue en [now] con lo que le quedaba al apagado.
  SoundSession resume(DateTime now) {
    if (status != SoundSessionStatus.paused) {
      return this;
    }
    final Duration? left = remaining;
    return SoundSession._(
      status: SoundSessionStatus.playing,
      soundId: soundId,
      endsAt: left == null ? null : now.toUtc().add(left),
    );
  }

  /// Cambia el apagado a [timer], contado desde [now]. Parada o con fallo no
  /// cambia nada.
  SoundSession withTimer(SleepTimerOption timer, DateTime now) => switch (status) {
        SoundSessionStatus.playing => SoundSession._(
            status: status,
            soundId: soundId,
            endsAt: SleepTimer.endsAt(timer, now),
          ),
        SoundSessionStatus.paused => SoundSession._(status: status, soundId: soundId, remaining: timer.duration),
        SoundSessionStatus.stopped || SoundSessionStatus.failed => this,
      };

  /// [soundId] no se pudo reproducir.
  SoundSession fail(String soundId) => SoundSession._(status: SoundSessionStatus.failed, soundId: soundId);

  SoundSession stop() => const SoundSession.stopped();

  /// Lo que falta para el apagado en [now] (nunca negativo), o `null` si no
  /// se apaga o no suena ni está en pausa.
  Duration? remainingAt(DateTime now) {
    switch (status) {
      case SoundSessionStatus.playing:
        final DateTime? end = endsAt;
        if (end == null) {
          return null;
        }
        final Duration left = end.difference(now);
        return left.isNegative ? Duration.zero : left;
      case SoundSessionStatus.paused:
        return remaining;
      case SoundSessionStatus.stopped:
      case SoundSessionStatus.failed:
        return null;
    }
  }

  /// Sonando, ya llegó la hora de apagado.
  bool isExpiredAt(DateTime now) {
    final DateTime? end = endsAt;
    return isPlaying && end != null && !now.isBefore(end);
  }

  /// El volumen relativo en [now] (la bajada del último minuto).
  double volumeFactorAt(DateTime now) => isPlaying ? SleepTimer.volumeFactor(endsAt: endsAt, now: now) : 1;

  @override
  List<Object?> get props => <Object?>[status, soundId, endsAt, remaining];

  @override
  bool get stringify => true;
}
