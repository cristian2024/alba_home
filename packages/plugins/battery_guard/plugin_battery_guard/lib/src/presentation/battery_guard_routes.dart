/// Rutas del plugin. Son absolutas y planas para que la app las añada tal
/// cual a su `GoRouter`.
abstract final class BatteryGuardRoutes {
  static const String base = '/battery';

  /// Batería crítica a pantalla completa (07.3).
  static const String critical = '$base/critical';

  /// Avisos de batería (08.3).
  static const String settings = '$base/settings';
}
