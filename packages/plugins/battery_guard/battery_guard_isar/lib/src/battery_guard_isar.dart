import 'package:battery_guard_domain/battery_guard_domain.dart';
import 'package:core_di/core_di.dart';
import 'package:storage_isar/adapter.dart';

import 'isar_battery_thresholds_repository.dart';
import 'models/isar_battery_thresholds.dart';

/// Adaptador Isar de los avisos de batería. Quien compone la app solo lo
/// elige, dentro de `IsarStorage(features: <IsarFeature>[BatteryGuardIsar()])`;
/// con la base abierta registra `BatteryThresholdsRepository`.
class BatteryGuardIsar implements IsarFeature {
  const BatteryGuardIsar();

  @override
  List<CollectionSchema<dynamic>> get schemas => const <CollectionSchema<dynamic>>[IsarBatteryThresholdsSchema];

  @override
  void register(ServiceLocator services, Isar isar) =>
      services.registerSingleton<BatteryThresholdsRepository>(IsarBatteryThresholdsRepository(isar));
}
