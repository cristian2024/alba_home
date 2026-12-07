/// Rutas de la alarma que otros plugins pueden abrir, sin importar
/// `plugin_alarm`. La alarma las usa como propias.
abstract final class AlarmPublicRoutes {
  /// La lista de alarmas (03.1): adonde lleva tocar la alarma junto a la
  /// hora, también cuando la batería la tapa con «En riesgo».
  static const String alarms = '/alarm';
}
