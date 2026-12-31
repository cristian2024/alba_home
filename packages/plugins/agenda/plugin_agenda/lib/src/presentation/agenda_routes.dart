/// Rutas del plugin. Son absolutas y planas para que la app las añada tal
/// cual a su `GoRouter`.
abstract final class AgendaRoutes {
  /// La lista (10.1, 10.1b y 10.2), la pantalla del modo.
  static const String base = '/agenda';

  /// Nuevo recordatorio o evento (10.3, 10.3b y 10.3c).
  static const String create = '$base/new';

  /// Editar (10.3d). Se abre con [editOf].
  static const String edit = '$base/edit/:id/:$dayParameter';

  /// La vez que se edita, como `2026-11-18`: en una serie importa cuál.
  static const String dayParameter = 'day';

  static String editOf(String id, DateTime day) =>
      '$base/edit/$id/${day.toIso8601String().substring(0, 10)}';

  /// El día de los parámetros de [edit]; `null` si no es una fecha.
  static DateTime? dayOf(Map<String, String> parameters) {
    final DateTime? day = DateTime.tryParse(parameters[dayParameter] ?? '');
    return day == null ? null : DateTime.utc(day.year, day.month, day.day);
  }

  /// El aviso abierto (10.10 y 10.11) y posponer (10.10b).
  static const String alert = '$base/alert';
}
