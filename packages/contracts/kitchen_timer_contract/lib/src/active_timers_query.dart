import 'active_timer.dart';

/// Capacidad que registran los temporizadores de cocina: cuáles hay en
/// marcha, en pausa o terminados sin dar por vistos. La puede usar, por
/// ejemplo, la batería o la alarma para no molestar con la cocina en marcha.
abstract interface class ActiveTimersQuery {
  /// Los temporizadores, del más antiguo al más nuevo. Emite al suscribirse y
  /// cada vez que se crea, cambia o quita uno (no cada segundo).
  Stream<List<ActiveTimer>> watchActiveTimers();
}
