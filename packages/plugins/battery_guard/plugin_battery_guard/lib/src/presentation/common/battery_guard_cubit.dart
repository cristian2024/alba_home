import 'dart:async';

import 'package:battery_guard_domain/battery_guard_domain.dart';
import 'package:bloc/bloc.dart';

import '../../domain/battery_guard_service.dart';
import '../../domain/battery_threshold_steps.dart';

/// El estado de la batería para sus pantallas: la crítica (07.3) y los
/// avisos de batería (08.3).
class BatteryGuardCubit extends Cubit<BatteryGuardSnapshot> {
  BatteryGuardCubit(this._service) : super(_service.current) {
    _subscription = _service.changes.listen(emit);
  }

  final BatteryGuardService _service;
  late final StreamSubscription<BatteryGuardSnapshot> _subscription;

  /// «Entendido» en la batería crítica.
  void acknowledgeCritical() =>
      _service.acknowledge(BatteryWarningKind.critical);

  /// Sube o baja un umbral un paso; en el límite no hace nada.
  Future<void> step(BatteryThresholdKind kind, {required bool up}) async {
    final BatteryThresholds? next = BatteryThresholdSteps.step(
      state.thresholds,
      kind,
      up: up,
    );
    if (next != null) {
      await _service.saveThresholds(next);
    }
  }

  /// Sin esperar a la cancelación: con el reloj simulado de testWidgets no
  /// termina.
  @override
  Future<void> close() {
    unawaited(_subscription.cancel());
    return super.close();
  }
}
