import 'package:battery_guard_domain/battery_guard_domain.dart';

/// Los tres umbrales de 08.3.
enum BatteryThresholdKind { low, high, temperature }

/// Sube o baja un umbral un paso, sin salir de su rango. Devuelve `null` si
/// ya está en el límite.
abstract final class BatteryThresholdSteps {
  static BatteryThresholds? step(
    BatteryThresholds thresholds,
    BatteryThresholdKind kind, {
    required bool up,
  }) {
    final int sign = up ? 1 : -1;
    return switch (kind) {
      BatteryThresholdKind.low => _within(
        thresholds.low + sign * BatteryThresholds.lowStep,
        BatteryThresholds.minLow,
        BatteryThresholds.maxLow,
        (int value) => thresholds.copyWith(low: value),
      ),
      BatteryThresholdKind.high => _within(
        thresholds.high + sign * BatteryThresholds.highStep,
        BatteryThresholds.minHigh,
        BatteryThresholds.maxHigh,
        (int value) => thresholds.copyWith(high: value),
      ),
      BatteryThresholdKind.temperature => _within(
        thresholds.temperature + sign * BatteryThresholds.temperatureStep,
        BatteryThresholds.minTemperature,
        BatteryThresholds.maxTemperature,
        (int value) => thresholds.copyWith(temperature: value),
      ),
    };
  }

  /// Si [kind] puede subir ([up]) o bajar otro paso.
  static bool canStep(
    BatteryThresholds thresholds,
    BatteryThresholdKind kind, {
    required bool up,
  }) => step(thresholds, kind, up: up) != null;

  static BatteryThresholds? _within(
    int value,
    int min,
    int max,
    BatteryThresholds Function(int value) apply,
  ) => value < min || value > max ? null : apply(value);
}
