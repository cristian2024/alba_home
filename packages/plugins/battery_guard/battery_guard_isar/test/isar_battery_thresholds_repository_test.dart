import 'dart:io';

import 'package:battery_guard_domain/battery_guard_domain.dart';
import 'package:battery_guard_domain/testing.dart';
import 'package:battery_guard_isar/battery_guard_isar.dart';
import 'package:battery_guard_isar/src/isar_battery_thresholds_repository.dart';
import 'package:core_di/core_di.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:storage_isar/adapter.dart';
import 'package:storage_isar/storage_isar.dart';
import 'package:storage_isar/testing.dart';

/// Los avisos de batería sobre Isar tal como lo compone una app: [IsarStorage] con
/// [BatteryGuardIsar], en un locator propio y un directorio temporal.
class _TestStorage {
  _TestStorage._(this.services, this._directory);

  final ServiceLocator services;
  final Directory _directory;

  BatteryThresholdsRepository get repository => services.get<BatteryThresholdsRepository>();

  static Future<_TestStorage> open() async {
    final Directory directory = Directory.systemTemp.createTempSync('battery_guard_isar_test');
    final ServiceLocator services = ServiceLocator();
    await IsarStorage(directory: directory.path, features: const <IsarFeature>[BatteryGuardIsar()]).register(services);
    return _TestStorage._(services, directory);
  }

  Future<void> close() async {
    await services.reset();
    _directory.deleteSync(recursive: true);
  }
}

void main() {
  setUpAll(initializeIsarForTests);

  final Map<BatteryThresholdsRepository, _TestStorage> storages = <BatteryThresholdsRepository, _TestStorage>{};
  batteryThresholdsRepositoryContract(
    'Isar',
    create: () async {
      final _TestStorage storage = await _TestStorage.open();
      storages[storage.repository] = storage;
      return storage.repository;
    },
    dispose: (BatteryThresholdsRepository repository) => storages.remove(repository)!.close(),
  );

  test('BatteryGuardIsar aporta su colección y registra el repositorio Isar', () async {
    final _TestStorage storage = await _TestStorage.open();
    addTearDown(storage.close);

    expect(
      const BatteryGuardIsar().schemas.map((CollectionSchema<dynamic> schema) => schema.name),
      <String>['IsarBatteryThresholds'],
    );
    expect(storage.repository, isA<IsarBatteryThresholdsRepository>());
  });
}
