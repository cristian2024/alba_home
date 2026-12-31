/// Dobles de prueba y tests de contrato de `clock_contract`.
library;

import 'dart:async';

import 'clock_contract.dart';
import 'src/testing/night_hours_samples.dart';

export 'src/testing/night_hours_query_contract.dart';
export 'src/testing/night_hours_samples.dart';
export 'src/testing/night_mode_query_contract.dart';

/// [NightModeQuery] en memoria: el test fija la fase. Cumple
/// `nightModeQueryContract`.
class InMemoryNightModeQuery implements NightModeQuery {
  InMemoryNightModeQuery({NightPhase phase = NightPhase.day}) : _phase = phase;

  final StreamController<NightPhase> _changes =
      StreamController<NightPhase>.broadcast();
  NightPhase _phase;

  NightPhase get phase => _phase;

  set phase(NightPhase value) {
    _phase = value;
    _changes.add(value);
  }

  @override
  Stream<NightPhase> watchPhase() =>
      _replayCurrent(() => _phase, _changes.stream);

  /// Cierra el stream.
  Future<void> close() => _changes.close();
}

/// [NightHoursQuery] en memoria: el test fija el horario. Cumple
/// `nightHoursQueryContract`.
class InMemoryNightHoursQuery implements NightHoursQuery {
  /// Sin [hours], [NightHoursSamples.standard].
  InMemoryNightHoursQuery({NightHours? hours})
    : _hours = hours ?? NightHoursSamples.standard;

  final StreamController<NightHours> _changes =
      StreamController<NightHours>.broadcast();
  NightHours _hours;

  NightHours get hours => _hours;

  set hours(NightHours value) {
    _hours = value;
    _changes.add(value);
  }

  @override
  Stream<NightHours> watchNightHours() =>
      _replayCurrent(() => _hours, _changes.stream);

  /// Cierra el stream.
  Future<void> close() => _changes.close();
}

/// Emite [current] al suscribirse y después [changes], suscribiéndose en el
/// mismo momento para no perder nada.
Stream<T> _replayCurrent<T>(T Function() current, Stream<T> changes) {
  StreamSubscription<T>? subscription;
  late final StreamController<T> controller;
  controller = StreamController<T>(
    onListen: () {
      controller.add(current());
      subscription = changes.listen(controller.add, onDone: controller.close);
    },
    // No devuelve el futuro de cancel(): `first` lo esperaría y, con el reloj
    // simulado de testWidgets, no se completa.
    onCancel: () {
      unawaited(subscription?.cancel());
    },
  );
  return controller.stream;
}
