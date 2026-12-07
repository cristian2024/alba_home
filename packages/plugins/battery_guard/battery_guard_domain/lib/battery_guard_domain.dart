/// Dominio de los avisos de batería: [BatteryThresholds], [BatteryGuard],
/// [DischargeTracker] y [BatteryThresholdsRepository]. Dart puro.
library;

export 'package:core_battery/core_battery.dart' show BatteryChargeState, BatteryStatus;

export 'src/battery_guard.dart';
export 'src/battery_thresholds.dart';
export 'src/battery_thresholds_repository.dart';
export 'src/battery_warning.dart';
export 'src/discharge_tracker.dart';
