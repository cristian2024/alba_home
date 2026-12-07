import 'package:equatable/equatable.dart';

/// Los umbrales que el usuario ajusta en 08.3. La batería crítica (5 %) y su
/// recordatorio (3 %) son fijos.
class BatteryThresholds extends Equatable {
  BatteryThresholds({this.low = defaultLow, this.high = defaultHigh, this.temperature = defaultTemperature}) {
    _check(low, minLow, maxLow, 'low');
    _check(high, minHigh, maxHigh, 'high');
    _check(temperature, minTemperature, maxTemperature, 'temperature');
  }

  static const int defaultLow = 20;
  static const int minLow = 10;
  static const int maxLow = 40;
  static const int lowStep = 5;

  static const int defaultHigh = 80;
  static const int minHigh = 60;
  static const int maxHigh = 95;
  static const int highStep = 5;

  static const int defaultTemperature = 42;
  static const int minTemperature = 38;
  static const int maxTemperature = 50;
  static const int temperatureStep = 1;

  /// Por debajo, la batería es crítica (pantalla completa, 07.3).
  static const int critical = 5;

  /// Tras aceptar la crítica, se recuerda otra vez a este nivel.
  static const int criticalReminder = 3;

  /// «No llega a la alarma» (07.5) solo mira las alarmas de aquí a este
  /// plazo: la noche que viene. Una alarma de dentro de varios días siempre
  /// quedaría «en riesgo» con el consumo supuesto, aunque la batería esté
  /// llena y vaya a cargarse antes.
  static const Duration alarmHorizon = Duration(hours: 12);

  /// Batería baja: aviso para enchufar (07.2).
  final int low;

  /// Carga alta: aviso para desenchufar (07.1).
  final int high;

  /// Temperatura en °C a partir de la que avisa (07.4).
  final int temperature;

  BatteryThresholds copyWith({int? low, int? high, int? temperature}) => BatteryThresholds(
        low: low ?? this.low,
        high: high ?? this.high,
        temperature: temperature ?? this.temperature,
      );

  static void _check(int value, int min, int max, String name) {
    if (value < min || value > max) {
      throw ArgumentError.value(value, name, 'debe estar entre $min y $max');
    }
  }

  @override
  List<Object?> get props => <Object?>[low, high, temperature];

  @override
  bool get stringify => true;
}
