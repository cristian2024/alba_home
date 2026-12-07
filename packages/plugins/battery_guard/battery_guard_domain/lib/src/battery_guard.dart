import 'package:core_battery/core_battery.dart';

import 'battery_thresholds.dart';
import 'battery_warning.dart';
import 'discharge_tracker.dart';

/// Decide qué avisos de batería están activos y cuáles ya aceptó el usuario.
///
/// - **Crítica** (≤ 5 % sin cargador): pantalla completa. Aceptada, vuelve al
///   3 %.
/// - **No llega a la alarma** (sin cargador, si la próxima alarma suena
///   dentro de [BatteryThresholds.alarmHorizon] y con el consumo aprendido
///   llegaría por debajo del 5 %).
/// - **Temperatura** (≥ el umbral, con o sin cargador).
/// - **Baja** (≤ el umbral sin cargador y por encima de la crítica).
/// - **Carga alta** (≥ el umbral con el cargador puesto).
///
/// «Entendido» ([acknowledge]) oculta el banner o la pantalla hasta que el
/// aviso deja de cumplirse; después puede volver.
class BatteryGuard {
  BatteryGuard({DischargeTracker? tracker}) : tracker = tracker ?? DischargeTracker();

  final DischargeTracker tracker;

  /// Avisos aceptados, con el nivel al aceptarlos.
  final Map<BatteryWarningKind, int> _acknowledged = <BatteryWarningKind, int>{};
  Map<BatteryWarningKind, BatteryWarning> _active = <BatteryWarningKind, BatteryWarning>{};

  /// Los avisos activos con [status] en [now] (UTC), por prioridad.
  /// [nextAlarmAt] es la próxima alarma, si hay.
  List<BatteryWarning> evaluate({
    required BatteryStatus status,
    required BatteryThresholds thresholds,
    required DateTime now,
    DateTime? nextAlarmAt,
  }) {
    tracker.record(status, now);
    final int level = status.level;
    final bool unplugged = !status.isPluggedIn;
    final double? temperature = status.temperatureCelsius;
    final List<BatteryWarning> found = <BatteryWarning>[
      if (unplugged && level <= BatteryThresholds.critical)
        BatteryWarning(kind: BatteryWarningKind.critical, level: level),
      if (unplugged &&
          level > BatteryThresholds.critical &&
          nextAlarmAt != null &&
          nextAlarmAt.isAfter(now) &&
          nextAlarmAt.difference(now) <= BatteryThresholds.alarmHorizon &&
          tracker.levelAfter(level, nextAlarmAt.difference(now)) < BatteryThresholds.critical)
        BatteryWarning(kind: BatteryWarningKind.notEnoughForAlarm, level: level, alarmAt: nextAlarmAt.toUtc()),
      if (temperature != null && temperature >= thresholds.temperature)
        BatteryWarning(kind: BatteryWarningKind.hot, level: level, temperatureCelsius: temperature),
      if (unplugged && level <= thresholds.low && level > BatteryThresholds.critical)
        BatteryWarning(kind: BatteryWarningKind.low, level: level),
      if (!unplugged && level >= thresholds.high) BatteryWarning(kind: BatteryWarningKind.high, level: level),
    ];
    _active = <BatteryWarningKind, BatteryWarning>{for (final BatteryWarning warning in found) warning.kind: warning};
    // Lo que ya no se cumple se puede volver a avisar.
    _acknowledged.removeWhere((BatteryWarningKind kind, int at) => !_active.containsKey(kind));
    final int? criticalAt = _acknowledged[BatteryWarningKind.critical];
    if (criticalAt != null && criticalAt > BatteryThresholds.criticalReminder && level <= BatteryThresholds.criticalReminder) {
      _acknowledged.remove(BatteryWarningKind.critical);
    }
    return <BatteryWarning>[
      for (final BatteryWarning warning in found)
        _acknowledged.containsKey(warning.kind)
            ? BatteryWarning(
                kind: warning.kind,
                level: warning.level,
                temperatureCelsius: warning.temperatureCelsius,
                alarmAt: warning.alarmAt,
                acknowledged: true,
              )
            : warning,
    ];
  }

  /// El usuario pulsó «Entendido» en [kind]. Sin ese aviso activo, no hace
  /// nada.
  void acknowledge(BatteryWarningKind kind) {
    final BatteryWarning? warning = _active[kind];
    if (warning != null) {
      _acknowledged[kind] = warning.level;
    }
  }
}
