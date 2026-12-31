import 'package:agenda_domain/agenda_domain.dart';
import 'package:core_di/core_di.dart';
import 'package:storage_isar/adapter.dart';

import 'isar_agenda_repository.dart';
import 'models/isar_agenda_entry.dart';

/// Adaptador Isar de la agenda. Quien compone la app solo lo elige, dentro de
/// `IsarStorage(features: <IsarFeature>[AgendaIsar()])`; con la base abierta
/// registra `AgendaRepository` en el `ServiceLocator`.
class AgendaIsar implements IsarFeature {
  const AgendaIsar();

  @override
  List<CollectionSchema<dynamic>> get schemas =>
      const <CollectionSchema<dynamic>>[IsarAgendaEntrySchema];

  @override
  void register(ServiceLocator services, Isar isar) =>
      services.registerSingleton<AgendaRepository>(IsarAgendaRepository(isar));
}
