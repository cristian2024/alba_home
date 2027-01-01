import 'package:wall_clock/wall_clock.dart';

import 'domain/battery_guard_service.dart';

/// Todo lo que necesitan las pantallas de la batería. El plugin lo registra
/// en su scope de `core_di` durante `initialize()`.
class BatteryGuardDependencies {
  const BatteryGuardDependencies({
    required this.service,
    required this.wallClock,
  });

  final BatteryGuardService service;
  final WallClock wallClock;
}
