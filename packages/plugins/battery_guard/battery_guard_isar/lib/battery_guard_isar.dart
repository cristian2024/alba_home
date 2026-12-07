/// Adaptador Isar de los avisos de batería. Quien compone la app solo elige
/// [BatteryGuardIsar]; el plugin pide `BatteryThresholdsRepository` al
/// `ServiceLocator` sin saber que detrás hay Isar.
library;

export 'src/battery_guard_isar.dart';
