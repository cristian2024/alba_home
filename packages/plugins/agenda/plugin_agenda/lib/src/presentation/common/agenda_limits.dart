/// Los límites que decide la agenda al mostrar las cosas.
abstract final class AgendaLimits {
  /// Los días de la lista que mira el bloque del reloj: hoy y mañana.
  static const int clockDays = 2;

  /// Hasta cuánto antes un aviso dice «Empieza en 1 h»; con más, dice el día.
  static const Duration startsIn = Duration(hours: 12);

  /// Los días de lunes a viernes.
  static const int workDays = 5;
}
