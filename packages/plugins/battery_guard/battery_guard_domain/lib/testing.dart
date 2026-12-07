/// Dobles de prueba y tests de contrato de `battery_guard_domain`.
library;

import 'dart:async';

import 'battery_guard_domain.dart';

export 'src/testing/battery_thresholds_repository_contract.dart';

/// [BatteryThresholdsRepository] en memoria. Cumple
/// `batteryThresholdsRepositoryContract`.
class InMemoryBatteryThresholdsRepository implements BatteryThresholdsRepository {
  InMemoryBatteryThresholdsRepository({BatteryThresholds? thresholds}) : _thresholds = thresholds;

  final StreamController<BatteryThresholds> _changes = StreamController<BatteryThresholds>.broadcast();
  BatteryThresholds? _thresholds;

  BatteryThresholds get _current => _thresholds ?? BatteryThresholds();

  @override
  Future<BatteryThresholds> get() async => _current;

  @override
  Future<void> save(BatteryThresholds thresholds) async {
    _thresholds = thresholds;
    _changes.add(thresholds);
  }

  @override
  Stream<BatteryThresholds> watch() {
    StreamSubscription<BatteryThresholds>? subscription;
    late final StreamController<BatteryThresholds> controller;
    controller = StreamController<BatteryThresholds>(
      onListen: () {
        controller.add(_current);
        subscription = _changes.stream.listen(controller.add, onDone: controller.close);
      },
      // No devuelve el futuro de cancel(): `first` lo esperaría y, con el
      // reloj simulado de testWidgets, no se completa.
      onCancel: () {
        unawaited(subscription?.cancel());
      },
    );
    return controller.stream;
  }

  /// Cierra el stream.
  Future<void> close() => _changes.close();
}
