import 'dart:io';

import 'package:core_di/core_di.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kitchen_timer_domain/kitchen_timer_domain.dart';
import 'package:kitchen_timer_domain/testing.dart';
import 'package:kitchen_timer_isar/kitchen_timer_isar.dart';
import 'package:kitchen_timer_isar/src/isar_kitchen_timer_repository.dart';
import 'package:kitchen_timer_isar/src/kitchen_timer_mapper.dart';
import 'package:kitchen_timer_isar/src/models/isar_kitchen_timer.dart';
import 'package:kitchen_timer_isar/src/models/isar_saved_time.dart';
import 'package:storage_isar/adapter.dart';
import 'package:storage_isar/storage_isar.dart';
import 'package:storage_isar/testing.dart';

/// La cocina sobre Isar tal como la compone una app: [IsarStorage] con
/// [KitchenTimerIsar], en un locator propio y un directorio temporal.
class _TestStorage {
  _TestStorage._(this.services, this._directory);

  final ServiceLocator services;
  final Directory _directory;

  KitchenTimerRepository get repository => services.get<KitchenTimerRepository>();

  static Future<_TestStorage> open() async {
    final Directory directory = Directory.systemTemp.createTempSync('kitchen_timer_isar_test');
    final ServiceLocator services = ServiceLocator();
    await IsarStorage(directory: directory.path, features: const <IsarFeature>[KitchenTimerIsar()]).register(services);
    return _TestStorage._(services, directory);
  }

  Future<void> close() async {
    await services.reset();
    _directory.deleteSync(recursive: true);
  }
}

void main() {
  setUpAll(initializeIsarForTests);

  final Map<KitchenTimerRepository, _TestStorage> storages = <KitchenTimerRepository, _TestStorage>{};
  kitchenTimerRepositoryContract(
    'Isar',
    create: () async {
      final _TestStorage storage = await _TestStorage.open();
      storages[storage.repository] = storage;
      return storage.repository;
    },
    dispose: (KitchenTimerRepository repository) => storages.remove(repository)!.close(),
  );

  test('KitchenTimerIsar aporta sus colecciones y registra el repositorio Isar', () async {
    final _TestStorage storage = await _TestStorage.open();
    addTearDown(storage.close);

    expect(
      const KitchenTimerIsar().schemas.map((CollectionSchema<dynamic> schema) => schema.name),
      <String>['IsarKitchenTimer', 'IsarSavedTime', 'IsarKitchenSettings'],
    );
    expect(storage.repository, isA<IsarKitchenTimerRepository>());
  });

  test('el mapeo devuelve las fechas en UTC aunque Isar las dé en hora local', () {
    final DateTime noon = DateTime.utc(2026, 11, 18, 18, 30);
    final KitchenTimer pasta =
        KitchenTimer.start(id: 'p', name: 'Pasta', duration: const Duration(minutes: 10), now: noon);
    final IsarKitchenTimer model = KitchenTimerMapper.toIsar(pasta)
      ..endsAt = pasta.endsAt!.toLocal()
      ..createdAt = pasta.createdAt.toLocal();
    final SavedTime tea = SavedTime(id: 't', name: 'Té', duration: const Duration(minutes: 4), lastUsedAt: noon);
    final IsarSavedTime savedModel = KitchenTimerMapper.savedToIsar(tea)..lastUsedAt = noon.toLocal();

    final KitchenTimer back = KitchenTimerMapper.fromIsar(model);
    expect(back, pasta);
    expect(back.endsAt!.isUtc, isTrue);
    expect(KitchenTimerMapper.savedFromIsar(savedModel).lastUsedAt.isUtc, isTrue);
  });
}
