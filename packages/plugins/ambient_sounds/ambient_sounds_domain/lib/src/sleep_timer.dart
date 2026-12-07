/// Las opciones del apagado automático (04.3).
enum SleepTimerOption {
  minutes15(Duration(minutes: 15)),
  minutes30(Duration(minutes: 30)),
  minutes45(Duration(minutes: 45)),
  hour1(Duration(hours: 1)),
  hours2(Duration(hours: 2)),

  /// «No apagar».
  never(null);

  const SleepTimerOption(this.duration);

  /// La de Penpot: 30 min.
  static const SleepTimerOption standard = minutes30;

  /// Cuánto suena; `null` en [never].
  final Duration? duration;
}

/// Cuándo se apaga el sonido y cómo baja en el último minuto.
abstract final class SleepTimer {
  /// El último minuto baja poco a poco para no despertar.
  static const Duration fadeOut = Duration(minutes: 1);

  /// La hora de apagado (UTC) si empieza en [from], o `null` sin apagado.
  static DateTime? endsAt(SleepTimerOption option, DateTime from) {
    final Duration? duration = option.duration;
    return duration == null ? null : from.toUtc().add(duration);
  }

  /// El volumen relativo en [now]: 1 hasta el último minuto, después baja en
  /// línea recta hasta 0 en [endsAt]. Sin apagado, siempre 1.
  static double volumeFactor({required DateTime? endsAt, required DateTime now}) {
    if (endsAt == null) {
      return 1;
    }
    final Duration remaining = endsAt.difference(now);
    if (remaining >= fadeOut) {
      return 1;
    }
    if (remaining <= Duration.zero) {
      return 0;
    }
    return remaining.inMilliseconds / fadeOut.inMilliseconds;
  }
}
