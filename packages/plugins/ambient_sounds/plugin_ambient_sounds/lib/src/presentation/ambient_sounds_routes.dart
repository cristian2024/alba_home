/// Rutas del plugin. Son absolutas y planas para que la app las añada tal
/// cual a su `GoRouter`.
abstract final class AmbientSoundsRoutes {
  static const String base = '/sounds';
  static const String timer = '$base/timer';
}
