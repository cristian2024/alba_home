import 'dart:io';

import 'package:agenda_domain/agenda_domain.dart';
import 'package:agenda_domain/testing.dart';
import 'package:agenda_isar/agenda_isar.dart';
import 'package:agenda_isar/src/agenda_mapper.dart';
import 'package:agenda_isar/src/isar_agenda_repository.dart';
import 'package:agenda_isar/src/models/isar_agenda_entry.dart';
import 'package:core_di/core_di.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:storage_isar/adapter.dart';
import 'package:storage_isar/storage_isar.dart';
import 'package:storage_isar/testing.dart';

/// La agenda sobre Isar tal como la compone una app: [IsarStorage] con
/// [AgendaIsar], en un locator propio y un directorio temporal.
class _TestStorage {
  _TestStorage._(this.services, this._directory);

  final ServiceLocator services;
  final Directory _directory;

  AgendaRepository get repository => services.get<AgendaRepository>();

  static Future<_TestStorage> open() async {
    final Directory directory = Directory.systemTemp.createTempSync(
      'agenda_isar_test',
    );
    final ServiceLocator services = ServiceLocator();
    await IsarStorage(
      directory: directory.path,
      features: const <IsarFeature>[AgendaIsar()],
    ).register(services);
    return _TestStorage._(services, directory);
  }

  Future<void> close() async {
    await services.reset();
    _directory.deleteSync(recursive: true);
  }
}

void main() {
  setUpAll(initializeIsarForTests);

  final Map<AgendaRepository, _TestStorage> storages =
      <AgendaRepository, _TestStorage>{};
  agendaRepositoryContract(
    'Isar',
    create: () async {
      final _TestStorage storage = await _TestStorage.open();
      storages[storage.repository] = storage;
      return storage.repository;
    },
    dispose: (AgendaRepository repository) =>
        storages.remove(repository)!.close(),
  );

  test(
    'AgendaIsar aporta su colección y registra el repositorio Isar',
    () async {
      final _TestStorage storage = await _TestStorage.open();
      addTearDown(storage.close);

      expect(
        const AgendaIsar().schemas.map(
          (CollectionSchema<dynamic> schema) => schema.name,
        ),
        <String>['IsarAgendaEntry'],
      );
      expect(storage.repository, isA<IsarAgendaRepository>());
    },
  );

  test(
    'el mapeo devuelve las fechas en UTC aunque Isar las dé en hora local',
    () {
      final DateTime now = DateTime.utc(2026, 11, 18, 18, 30);
      final DateTime wednesday = DateTime.utc(2026, 11, 18);
      final AgendaEntry entry = AgendaEntry(
        item: AgendaItem.reminder(
          id: 'r',
          name: 'Sacar la basura',
          firstDay: wednesday,
          time: AgendaTime(20, 0),
          repeat: const RepeatsDaily(),
          skippedDays: <DateTime>{DateTime.utc(2026, 12, 25)},
        ),
        scheduledFrom: now,
        doneThrough: wednesday,
        snoozedDay: wednesday,
        snoozedUntil: now,
      );
      final IsarAgendaEntry model = AgendaMapper.toIsar(entry);
      model
        ..firstDay = model.firstDay.toLocal()
        ..skippedDays = model.skippedDays
            .map((DateTime day) => day.toLocal())
            .toList()
        ..scheduledFrom = model.scheduledFrom.toLocal()
        ..doneThrough = model.doneThrough!.toLocal()
        ..snoozedDay = model.snoozedDay!.toLocal()
        ..snoozedUntil = model.snoozedUntil!.toLocal();

      expect(AgendaMapper.fromIsar(model), entry);
    },
  );
}
