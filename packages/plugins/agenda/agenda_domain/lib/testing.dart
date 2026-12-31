/// Dobles de prueba y tests de contrato de `agenda_domain`.
library;

import 'dart:async';

import 'agenda_domain.dart';

export 'src/testing/agenda_repository_contract.dart';

/// [AgendaRepository] en memoria. Cumple `agendaRepositoryContract`.
class InMemoryAgendaRepository implements AgendaRepository {
  final Map<String, AgendaEntry> _entries = <String, AgendaEntry>{};
  final StreamController<List<AgendaEntry>> _changes =
      StreamController<List<AgendaEntry>>.broadcast();

  List<AgendaEntry> get _sorted => _entries.values.toList()
    ..sort((AgendaEntry a, AgendaEntry b) => a.item.id.compareTo(b.item.id));

  @override
  Stream<List<AgendaEntry>> watchEntries() {
    StreamSubscription<List<AgendaEntry>>? subscription;
    late final StreamController<List<AgendaEntry>> controller;
    controller = StreamController<List<AgendaEntry>>(
      // Se suscribe a la vez que emite lo actual, para no perder nada.
      onListen: () {
        controller.add(_sorted);
        subscription = _changes.stream.listen(
          controller.add,
          onDone: controller.close,
        );
      },
      // No devuelve el futuro de cancel(): `first` lo esperaría y, con el
      // reloj simulado de testWidgets, no se completa.
      onCancel: () {
        unawaited(subscription?.cancel());
      },
    );
    return controller.stream;
  }

  @override
  Future<List<AgendaEntry>> getEntries() async => _sorted;

  @override
  Future<AgendaEntry?> getEntry(String id) async => _entries[id];

  @override
  Future<void> saveEntries(List<AgendaEntry> entries) async {
    if (entries.isEmpty) {
      return;
    }
    for (final AgendaEntry entry in entries) {
      _entries[entry.item.id] = entry;
    }
    _changes.add(_sorted);
  }

  @override
  Future<void> deleteEntry(String id) async {
    if (_entries.remove(id) != null) {
      _changes.add(_sorted);
    }
  }

  /// Cierra el stream.
  Future<void> close() => _changes.close();
}
