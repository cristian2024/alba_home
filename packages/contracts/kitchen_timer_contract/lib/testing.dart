/// Dobles de prueba y tests de contrato de `kitchen_timer_contract`.
library;

import 'dart:async';

import 'kitchen_timer_contract.dart';

export 'src/testing/active_timers_query_contract.dart';

/// [ActiveTimersQuery] en memoria: el test fija los temporizadores. Cumple
/// `activeTimersQueryContract`.
class InMemoryActiveTimersQuery implements ActiveTimersQuery {
  InMemoryActiveTimersQuery({List<ActiveTimer> timers = const <ActiveTimer>[]}) : _timers = timers;

  final StreamController<List<ActiveTimer>> _changes = StreamController<List<ActiveTimer>>.broadcast();
  List<ActiveTimer> _timers;

  List<ActiveTimer> get timers => _timers;

  set timers(List<ActiveTimer> value) {
    _timers = List<ActiveTimer>.unmodifiable(value);
    _changes.add(_timers);
  }

  @override
  Stream<List<ActiveTimer>> watchActiveTimers() {
    StreamSubscription<List<ActiveTimer>>? subscription;
    late final StreamController<List<ActiveTimer>> controller;
    controller = StreamController<List<ActiveTimer>>(
      onListen: () {
        controller.add(_timers);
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
