import 'package:core_battery/core_battery.dart';
import 'package:core_di/core_di.dart';

import 'android_battery_reader.dart';

/// Registra [BatteryReader] leído de Android. No necesita permisos.
class BatteryReaderModule implements DependencyModule {
  const BatteryReaderModule();

  @override
  Future<void> register(ServiceLocator services) async =>
      services.registerSingleton<BatteryReader>(const AndroidBatteryReader());
}
