import 'settings_summary.dart';

/// Capacidad que registra el plugin dueño de una sección de Ajustes: su
/// resumen. Se registra con el nombre de la ruta de la pantalla de la
/// sección (`instanceName`), que es como la conoce el índice.
abstract interface class SettingsSummaryQuery {
  /// El resumen actual. Emite al suscribirse y cada vez que cambia.
  ///
  /// El texto va en el idioma del momento de emitirlo: quien lo muestra se
  /// vuelve a suscribir al cambiar de idioma.
  Stream<SettingsSummary> watchSettingsSummary();
}
