import 'package:equatable/equatable.dart';

/// Los avisos de batería, en el orden de prioridad de 09.2.
enum BatteryWarningKind {
  /// 3 · Crítica: pantalla completa.
  critical,

  /// 5 · Con lo que queda no llega a la próxima alarma.
  notEnoughForAlarm,

  /// 6 · El teléfono está caliente.
  hot,

  /// 7 · Batería baja.
  low,

  /// 8 · Carga alta, desenchufar.
  high,
}

/// Un aviso activo, con los datos para sus textos.
class BatteryWarning extends Equatable {
  const BatteryWarning({
    required this.kind,
    required this.level,
    this.temperatureCelsius,
    this.alarmAt,
    this.acknowledged = false,
  });

  final BatteryWarningKind kind;

  /// Nivel de la batería, 0 a 100.
  final int level;

  /// Solo en [BatteryWarningKind.hot].
  final double? temperatureCelsius;

  /// Solo en [BatteryWarningKind.notEnoughForAlarm]: la alarma en riesgo, UTC.
  final DateTime? alarmAt;

  /// El usuario ya pulsó «Entendido»: el banner o la pantalla no se muestran,
  /// pero el bloque junto a la hora sí.
  final bool acknowledged;

  @override
  List<Object?> get props => <Object?>[kind, level, temperatureCelsius, alarmAt, acknowledged];

  @override
  bool get stringify => true;
}
