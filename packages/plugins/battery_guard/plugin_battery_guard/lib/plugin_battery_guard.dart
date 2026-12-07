/// Plugin de los avisos de batería de Alba. Quien compone la app registra
/// [BatteryGuardPlugin] después de la alarma (para que encuentre
/// `NextAlarmQuery`) y añade sus rutas.
library;

export 'src/battery_guard_plugin.dart';
export 'src/presentation/battery_guard_routes.dart';
