/// Nombres de los canales que comparten la parte Dart y la de Kotlin.
abstract final class BatteryChannels {
  /// `current`: la lectura actual, como mapa.
  static const String methods = 'alba/battery_reader';

  /// Una lectura cada vez que Android emite `ACTION_BATTERY_CHANGED`.
  static const String status = 'alba/battery_reader/status';

  static const String currentMethod = 'current';
}

/// Claves del mapa que manda Kotlin.
abstract final class BatteryKeys {
  /// Porcentaje ya calculado (`level * 100 / scale`).
  static const String level = 'level';

  /// `BatteryManager.BATTERY_STATUS_*`.
  static const String status = 'status';

  /// `BatteryManager.EXTRA_PLUGGED`: 0 sin cargador.
  static const String plugged = 'plugged';

  /// Décimas de grado Celsius; ausente si el sistema no la da.
  static const String temperature = 'temperature';
}

/// Valores de `BatteryManager.BATTERY_STATUS_*`.
abstract final class AndroidBatteryStatus {
  static const int unknown = 1;
  static const int charging = 2;
  static const int discharging = 3;
  static const int notCharging = 4;
  static const int full = 5;
}
