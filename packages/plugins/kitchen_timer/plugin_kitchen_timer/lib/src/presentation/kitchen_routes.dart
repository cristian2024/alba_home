/// Rutas del plugin. Son absolutas y planas para que la app las añada tal
/// cual a su `GoRouter`.
abstract final class KitchenRoutes {
  /// La cocina (05.1, 05.2 y 05.2b), la pantalla del modo.
  static const String base = '/kitchen';

  /// Nuevo temporizador (05.3).
  static const String create = '$base/new';

  /// Nombre del temporizador (05.4). Devuelve el nombre con `pop`.
  static const String name = '$base/new/name';

  /// Todos los tiempos guardados (la ficha «Ver todos»). Devuelve con `pop`
  /// el id del tocado; se abre con un `SavedTimesRequest` en `extra`.
  static const String saved = '$base/saved';

  /// Editar o borrar un tiempo guardado. Se abre con [editSavedOf].
  static const String editSaved = '$base/saved/:id';

  static String editSavedOf(String id) => '$base/saved/$id';

  /// Terminado sonando (05.5) o varios terminados (05.6).
  static const String finished = '$base/finished';
}
