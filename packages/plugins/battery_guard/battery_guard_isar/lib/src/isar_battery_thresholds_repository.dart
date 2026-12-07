import 'package:battery_guard_domain/battery_guard_domain.dart';
import 'package:storage_isar/adapter.dart';

import 'models/isar_battery_thresholds.dart';

/// [BatteryThresholdsRepository] sobre Isar, en una sola fila. Pasa
/// `batteryThresholdsRepositoryContract`.
class IsarBatteryThresholdsRepository implements BatteryThresholdsRepository {
  IsarBatteryThresholdsRepository(this._isar);

  final Isar _isar;

  IsarCollection<IsarBatteryThresholds> get _rows => _isar.isarBatteryThresholds;

  @override
  Future<BatteryThresholds> get() async => _toDomain(await _rows.get(IsarBatteryThresholds.singletonId));

  @override
  Future<void> save(BatteryThresholds thresholds) => _isar.writeTxn(
        () => _rows.put(
          IsarBatteryThresholds()
            ..low = thresholds.low
            ..high = thresholds.high
            ..temperature = thresholds.temperature,
        ),
      );

  @override
  Stream<BatteryThresholds> watch() =>
      _rows.watchObject(IsarBatteryThresholds.singletonId, fireImmediately: true).map(_toDomain);

  static BatteryThresholds _toDomain(IsarBatteryThresholds? model) => model == null
      ? BatteryThresholds()
      : BatteryThresholds(low: model.low, high: model.high, temperature: model.temperature);
}
