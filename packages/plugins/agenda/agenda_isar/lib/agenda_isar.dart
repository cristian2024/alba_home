/// Adaptador Isar de la agenda. Quien compone la app solo elige [AgendaIsar];
/// el plugin pide `AgendaRepository` al `ServiceLocator` sin saber que detrás
/// hay Isar.
library;

export 'src/agenda_isar.dart';
