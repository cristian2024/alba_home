import 'night_hours.dart';

/// Capacidad que registra el reloj: su horario de noche. Sirve para saber si
/// una hora futura caerá de noche (`NightModeQuery` solo dice cómo está
/// ahora).
abstract interface class NightHoursQuery {
  /// El horario actual. Emite al suscribirse y cada vez que cambia.
  Stream<NightHours> watchNightHours();
}
