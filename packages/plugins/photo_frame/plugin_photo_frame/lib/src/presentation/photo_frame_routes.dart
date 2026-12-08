/// Rutas del plugin. Son absolutas y planas para que la app las añada tal
/// cual a su `GoRouter`.
abstract final class PhotoFrameRoutes {
  static const String base = '/photos';
  static const String interval = '$base/interval';
  static const String order = '$base/order';
}
