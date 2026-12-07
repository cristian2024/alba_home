import 'package:async/async.dart';
import 'package:test/test.dart';

import '../battery_thresholds.dart';
import '../battery_thresholds_repository.dart';

/// Tests de contrato de [BatteryThresholdsRepository]. Toda implementación
/// debe pasarlos.
///
/// - [create] devuelve un repositorio vacío.
/// - [dispose], si se da, lo libera al terminar.
void batteryThresholdsRepositoryContract(
  String implementation, {
  required Future<BatteryThresholdsRepository> Function() create,
  Future<void> Function(BatteryThresholdsRepository repository)? dispose,
}) {
  group('BatteryThresholdsRepository ($implementation)', () {
    late BatteryThresholdsRepository repository;
    final BatteryThresholds custom = BatteryThresholds(low: 30, high: 90, temperature: 45);

    setUp(() async => repository = await create());
    tearDown(() async => dispose?.call(repository));

    test('vacío da los umbrales de Penpot', () async {
      expect(await repository.get(), BatteryThresholds());
      expect(await repository.watch().first, BatteryThresholds());
    });

    test('guarda y sustituye los umbrales', () async {
      await repository.save(custom);
      expect(await repository.get(), custom);

      final BatteryThresholds other = custom.copyWith(low: 15);
      await repository.save(other);
      expect(await repository.get(), other);
    });

    test('watch emite los actuales y cada cambio', () async {
      final StreamQueue<BatteryThresholds> thresholds = StreamQueue<BatteryThresholds>(repository.watch());
      expect(await thresholds.next, BatteryThresholds());

      await repository.save(custom);
      await expectLater(thresholds, emitsThrough(custom));
      await thresholds.cancel();
    });
  });
}
