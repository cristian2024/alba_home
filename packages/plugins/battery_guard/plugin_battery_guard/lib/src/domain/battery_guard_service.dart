import 'dart:async';

import 'package:alarm_contract/alarm_contract.dart';
import 'package:battery_guard_domain/battery_guard_domain.dart';
import 'package:core_battery/core_battery.dart';
import 'package:core_utils/core_utils.dart';
import 'package:equatable/equatable.dart';

/// Lo que se sabe de la batería en un momento: la lectura, los umbrales, la
/// próxima alarma y los avisos que salen de todo ello.
class BatteryGuardSnapshot extends Equatable {
  const BatteryGuardSnapshot({
    required this.thresholds,
    this.status,
    this.nextAlarm,
    this.warnings = const <BatteryWarning>[],
  });

  /// `null` hasta la primera lectura.
  final BatteryStatus? status;
  final BatteryThresholds thresholds;
  final NextAlarm? nextAlarm;

  /// Los avisos activos, por prioridad, aceptados o no.
  final List<BatteryWarning> warnings;

  /// El aviso de [kind], si está activo.
  BatteryWarning? warning(BatteryWarningKind kind) {
    for (final BatteryWarning warning in warnings) {
      if (warning.kind == kind) {
        return warning;
      }
    }
    return null;
  }

  @override
  List<Object?> get props => <Object?>[status, thresholds, nextAlarm, warnings];
}

/// Junta la lectura de la batería, los umbrales guardados, la próxima alarma
/// (si la alarma está) y la hora, y recalcula los avisos con [BatteryGuard]
/// cada vez que algo cambia.
class BatteryGuardService {
  BatteryGuardService({
    required BatteryReader reader,
    required BatteryThresholdsRepository repository,
    required Clock clock,
    NextAlarmQuery? nextAlarm,
    BatteryGuard? guard,
  }) : _reader = reader,
       _repository = repository,
       _clock = clock,
       _nextAlarm = nextAlarm,
       _guard = guard ?? BatteryGuard(),
       _current = BatteryGuardSnapshot(thresholds: BatteryThresholds());

  final BatteryReader _reader;
  final BatteryThresholdsRepository _repository;
  final Clock _clock;
  final NextAlarmQuery? _nextAlarm;
  final BatteryGuard _guard;
  final StreamController<BatteryGuardSnapshot> _changes =
      StreamController<BatteryGuardSnapshot>.broadcast();
  final List<StreamSubscription<Object?>> _subscriptions =
      <StreamSubscription<Object?>>[];
  BatteryGuardSnapshot _current;

  BatteryGuardSnapshot get current => _current;

  /// Cada cambio de [current].
  Stream<BatteryGuardSnapshot> get changes => _changes.stream;

  /// Lee el estado de ahora y se suscribe a los cambios. Sin `first` sobre
  /// los streams: en testWidgets la cancelación no termina.
  Future<void> start() async {
    final BatteryStatus status = await _reader.current();
    final BatteryThresholds thresholds = await _repository.get();
    _evaluate(status: status, thresholds: thresholds);
    _subscriptions
      ..add(
        _reader.watchStatus().listen(
          (BatteryStatus status) => _evaluate(status: status),
        ),
      )
      ..add(
        _repository.watch().listen(
          (BatteryThresholds thresholds) => _evaluate(thresholds: thresholds),
        ),
      );
    final NextAlarmQuery? nextAlarm = _nextAlarm;
    if (nextAlarm != null) {
      _subscriptions.add(
        nextAlarm.watchNextAlarm().listen(
          (NextAlarm? next) => _evaluate(nextAlarm: () => next),
        ),
      );
    }
  }

  /// Recalcula con la hora de ahora: «no llega a la alarma» depende del
  /// tiempo que falta.
  void refresh() => _evaluate();

  /// El usuario pulsó «Entendido» (o «Hecho») en el aviso de [kind].
  void acknowledge(BatteryWarningKind kind) {
    _guard.acknowledge(kind);
    _evaluate();
  }

  /// Guarda otros umbrales; los avisos se recalculan al llegar de vuelta.
  Future<void> saveThresholds(BatteryThresholds thresholds) =>
      _repository.save(thresholds);

  void _evaluate({
    BatteryStatus? status,
    BatteryThresholds? thresholds,
    NextAlarm? Function()? nextAlarm,
  }) {
    final BatteryStatus? newStatus = status ?? _current.status;
    final BatteryThresholds newThresholds = thresholds ?? _current.thresholds;
    final NextAlarm? newNext = nextAlarm == null
        ? _current.nextAlarm
        : nextAlarm();
    final BatteryGuardSnapshot next = BatteryGuardSnapshot(
      status: newStatus,
      thresholds: newThresholds,
      nextAlarm: newNext,
      warnings: newStatus == null
          ? const <BatteryWarning>[]
          : _guard.evaluate(
              status: newStatus,
              thresholds: newThresholds,
              now: _clock.nowUtc(),
              nextAlarmAt: newNext?.ringsAt,
            ),
    );
    if (next == _current) {
      return;
    }
    _current = next;
    if (!_changes.isClosed) {
      _changes.add(next);
    }
  }

  /// Sin esperar a las cancelaciones: con el reloj simulado de testWidgets no
  /// terminan.
  void dispose() {
    for (final StreamSubscription<Object?> subscription in _subscriptions) {
      unawaited(subscription.cancel());
    }
    _subscriptions.clear();
    unawaited(_changes.close());
  }
}
