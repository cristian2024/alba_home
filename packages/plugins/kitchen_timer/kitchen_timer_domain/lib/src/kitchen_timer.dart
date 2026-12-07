import 'package:equatable/equatable.dart';

/// En qué está un temporizador en un instante dado.
enum KitchenTimerStatus {
  /// Cuenta hacia su hora de fin.
  running,

  /// Parado con el tiempo que le quedaba.
  paused,

  /// Llegó a su hora de fin y aún no se ha dado por visto.
  finished,
}

/// Un temporizador de cocina («Pasta, 10 min»).
///
/// En marcha guarda la hora de fin en UTC ([endsAt]), no el tiempo que
/// queda: así, si la app se cierra o el teléfono se reinicia, sigue contando y
/// al volver se sabe si ya terminó. En pausa guarda lo que le quedaba
/// ([pausedRemaining]). Terminado no se guarda aparte: es uno en marcha cuya
/// hora de fin ya pasó.
class KitchenTimer extends Equatable {
  /// Uno en marcha que termina en [endsAt]. Lanza [ArgumentError] si
  /// [duration] no es positiva, si [endsAt] o [createdAt] no están en UTC.
  KitchenTimer.running({
    required this.id,
    required this.name,
    required this.duration,
    required DateTime this.endsAt,
    required this.createdAt,
  }) : pausedRemaining = null {
    _check();
  }

  /// Uno en pausa al que le quedan [pausedRemaining]. Lanza [ArgumentError]
  /// si [duration] no es positiva, si lo que queda es negativo o si
  /// [createdAt] no está en UTC.
  KitchenTimer.paused({
    required this.id,
    required this.name,
    required this.duration,
    required Duration this.pausedRemaining,
    required this.createdAt,
  }) : endsAt = null {
    _check();
    if (pausedRemaining!.isNegative) {
      throw ArgumentError.value(pausedRemaining, 'pausedRemaining', 'no puede ser negativo');
    }
  }

  /// Empieza a contar [duration] desde [now].
  factory KitchenTimer.start({
    required String id,
    required String name,
    required Duration duration,
    required DateTime now,
  }) {
    final DateTime start = now.toUtc();
    return KitchenTimer.running(id: id, name: name, duration: duration, endsAt: start.add(duration), createdAt: start);
  }

  /// UUID v4.
  final String id;

  /// Nombre que le puso el usuario («Pasta»); puede estar vacío.
  final String name;

  /// Lo que dura en total, con los minutos añadidos. Sirve para el progreso y
  /// para «Temporizador de 10 min».
  final Duration duration;

  /// En marcha o terminado: cuándo termina, en UTC. `null` en pausa.
  final DateTime? endsAt;

  /// En pausa: lo que le quedaba. `null` en marcha.
  final Duration? pausedRemaining;

  /// Cuándo se creó, en UTC. Ordena los temporizadores.
  final DateTime createdAt;

  bool get isPaused => pausedRemaining != null;

  void _check() {
    if (duration <= Duration.zero) {
      throw ArgumentError.value(duration, 'duration', 'debe ser positiva');
    }
    if (!createdAt.isUtc) {
      throw ArgumentError.value(createdAt, 'createdAt', 'debe estar en UTC');
    }
    final DateTime? end = endsAt;
    if (end != null && !end.isUtc) {
      throw ArgumentError.value(end, 'endsAt', 'debe estar en UTC');
    }
  }

  KitchenTimerStatus status(DateTime now) {
    if (isPaused) {
      return KitchenTimerStatus.paused;
    }
    return endsAt!.isAfter(now) ? KitchenTimerStatus.running : KitchenTimerStatus.finished;
  }

  /// Lo que queda en [now]; cero si ya terminó.
  Duration remaining(DateTime now) {
    final Duration? paused = pausedRemaining;
    if (paused != null) {
      return paused;
    }
    final Duration left = endsAt!.difference(now);
    return left.isNegative ? Duration.zero : left;
  }

  /// Parte transcurrida en [now], de 0 a 1.
  double progress(DateTime now) {
    final double elapsed = 1 - remaining(now).inMicroseconds / duration.inMicroseconds;
    return elapsed.clamp(0, 1).toDouble();
  }

  /// Lo para en [now] con lo que le queda. Si ya está en pausa o terminado,
  /// lo devuelve igual.
  KitchenTimer pause(DateTime now) {
    if (status(now) != KitchenTimerStatus.running) {
      return this;
    }
    return KitchenTimer.paused(
      id: id,
      name: name,
      duration: duration,
      pausedRemaining: remaining(now),
      createdAt: createdAt,
    );
  }

  /// Sigue contando desde [now] lo que le quedaba. Si no está en pausa, lo
  /// devuelve igual.
  KitchenTimer resume(DateTime now) {
    final Duration? paused = pausedRemaining;
    if (paused == null) {
      return this;
    }
    return KitchenTimer.running(
      id: id,
      name: name,
      duration: duration,
      endsAt: now.toUtc().add(paused),
      createdAt: createdAt,
    );
  }

  /// Añade [extra] («+1 min»): en marcha retrasa la hora de fin; en pausa,
  /// suma a lo que queda; terminado vuelve a contar [extra] desde [now].
  KitchenTimer add(Duration extra, DateTime now) {
    final Duration? paused = pausedRemaining;
    final Duration longer = duration + extra;
    if (paused != null) {
      return KitchenTimer.paused(
        id: id,
        name: name,
        duration: longer,
        pausedRemaining: paused + extra,
        createdAt: createdAt,
      );
    }
    final DateTime end = endsAt!;
    final DateTime from = end.isAfter(now) ? end : now.toUtc();
    return KitchenTimer.running(id: id, name: name, duration: longer, endsAt: from.add(extra), createdAt: createdAt);
  }

  @override
  List<Object?> get props => <Object?>[id, name, duration, endsAt, pausedRemaining, createdAt];

  @override
  bool get stringify => true;
}
