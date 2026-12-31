/// Ids con los que los avisos se programan en el `AlarmScheduler`, que
/// comparten con la alarma y la cocina: llevan un prefijo propio para no tocar
/// nunca lo de otro plugin, y la hora, para que un aviso que suena y el
/// siguiente del mismo recordatorio no se pisen.
abstract final class AgendaScheduleIds {
  static const String prefix = 'agenda:';
  static const String _separator = '@';

  static String of(String itemId, DateTime at) =>
      '$prefix$itemId$_separator${at.toUtc().toIso8601String()}';

  static bool isOurs(String scheduledId) => scheduledId.startsWith(prefix);

  /// De qué elemento es [scheduledId], uno de los nuestros.
  static String itemIdOf(String scheduledId) =>
      scheduledId.substring(prefix.length, scheduledId.lastIndexOf(_separator));
}
