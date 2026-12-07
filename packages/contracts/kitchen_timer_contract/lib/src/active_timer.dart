import 'package:equatable/equatable.dart';

/// Un temporizador de cocina tal como lo ven otros plugins.
///
/// En marcha (o terminado) trae su hora de fin; en pausa, lo que le queda.
/// Quien lo muestra calcula la cuenta atrás con su propio reloj.
class ActiveTimer extends Equatable {
  const ActiveTimer({
    required this.timerId,
    required this.name,
    required this.duration,
    this.endsAt,
    this.pausedRemaining,
  }) : assert((endsAt == null) != (pausedRemaining == null), 'endsAt o pausedRemaining, uno de los dos');

  final String timerId;

  /// Nombre que le puso el usuario; puede estar vacío.
  final String name;

  /// Lo que dura en total, con los minutos añadidos.
  final Duration duration;

  /// En marcha o terminado: cuándo termina, en UTC. `null` en pausa.
  final DateTime? endsAt;

  /// En pausa: lo que le queda. `null` en marcha.
  final Duration? pausedRemaining;

  bool get isPaused => pausedRemaining != null;

  /// Si en [now] ya llegó a su hora de fin.
  bool isFinishedAt(DateTime now) => !isPaused && !endsAt!.isAfter(now);

  /// Lo que queda en [now]; cero si ya terminó.
  Duration remainingAt(DateTime now) {
    final Duration? paused = pausedRemaining;
    if (paused != null) {
      return paused;
    }
    final Duration left = endsAt!.difference(now);
    return left.isNegative ? Duration.zero : left;
  }

  @override
  List<Object?> get props => <Object?>[timerId, name, duration, endsAt, pausedRemaining];

  @override
  bool get stringify => true;
}
