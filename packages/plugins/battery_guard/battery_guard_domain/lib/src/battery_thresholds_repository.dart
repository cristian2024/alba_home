import 'battery_thresholds.dart';

/// Dónde se guardan los umbrales. Toda implementación pasa
/// `batteryThresholdsRepositoryContract` de
/// `package:battery_guard_domain/testing.dart`.
abstract interface class BatteryThresholdsRepository {
  /// Los guardados, o los de por defecto si aún no hay.
  Future<BatteryThresholds> get();

  Future<void> save(BatteryThresholds thresholds);

  /// Emite los umbrales al suscribirse y cada vez que se guardan otros.
  Stream<BatteryThresholds> watch();
}
