import 'package:core_battery/core_battery.dart';

import 'battery_channels.dart';

/// Convierte el mapa de Kotlin en [BatteryStatus].
abstract final class BatteryStatusMapper {
  /// El cargador manda sobre el estado: hay teléfonos que informan «sin
  /// cargar» desenchufados o «llena» tras quitar el cable.
  static BatteryStatus fromMap(Map<Object?, Object?> raw) {
    final int level = ((raw[BatteryKeys.level] as int?) ?? 0).clamp(0, 100);
    final int status = (raw[BatteryKeys.status] as int?) ?? AndroidBatteryStatus.unknown;
    final bool plugged = ((raw[BatteryKeys.plugged] as int?) ?? 0) != 0;
    final int? tenths = raw[BatteryKeys.temperature] as int?;
    return BatteryStatus(
      level: level,
      state: _state(status: status, plugged: plugged),
      temperatureCelsius: tenths == null ? null : tenths / 10,
    );
  }

  static BatteryChargeState _state({required int status, required bool plugged}) {
    if (status == AndroidBatteryStatus.unknown) {
      return BatteryChargeState.unknown;
    }
    if (!plugged) {
      return BatteryChargeState.discharging;
    }
    return switch (status) {
      AndroidBatteryStatus.charging => BatteryChargeState.charging,
      AndroidBatteryStatus.full => BatteryChargeState.full,
      _ => BatteryChargeState.notCharging,
    };
  }
}
