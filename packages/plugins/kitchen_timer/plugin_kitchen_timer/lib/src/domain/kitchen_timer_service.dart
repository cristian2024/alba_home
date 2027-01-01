import 'dart:async';

import 'package:core_alarm_scheduler/core_alarm_scheduler.dart';
import 'package:core_audio/core_audio.dart';
import 'package:core_events/core_events.dart';
import 'package:core_utils/core_utils.dart';
import 'package:equatable/equatable.dart';
import 'package:kitchen_timer_contract/kitchen_timer_contract.dart';
import 'package:kitchen_timer_domain/kitchen_timer_domain.dart';

import 'kitchen_sound.dart';
import 'use_cases/sync_timer_schedule.dart';

/// Lo que hay en la cocina en un instante: los temporizadores, los tiempos
/// guardados y la hora con la que se calculan las cuentas atrás.
class KitchenSnapshot extends Equatable {
  const KitchenSnapshot({
    required this.now,
    this.timers = const <KitchenTimer>[],
    this.savedTimes = const <SavedTime>[],
  });

  /// En UTC.
  final DateTime now;

  /// Del más antiguo al más nuevo.
  final List<KitchenTimer> timers;

  /// Del usado más recientemente al más antiguo.
  final List<SavedTime> savedTimes;

  /// Los que llegaron a su hora de fin y aún no se han dado por vistos.
  List<KitchenTimer> get finished => _withStatus(KitchenTimerStatus.finished);

  /// Los que están en marcha o en pausa.
  List<KitchenTimer> get active => timers
      .where(
        (KitchenTimer timer) =>
            timer.status(now) != KitchenTimerStatus.finished,
      )
      .toList();

  List<KitchenTimer> _withStatus(KitchenTimerStatus status) => timers
      .where((KitchenTimer timer) => timer.status(now) == status)
      .toList();

  KitchenSnapshot copyWith({
    DateTime? now,
    List<KitchenTimer>? timers,
    List<SavedTime>? savedTimes,
  }) => KitchenSnapshot(
    now: now ?? this.now,
    timers: timers ?? this.timers,
    savedTimes: savedTimes ?? this.savedTimes,
  );

  @override
  List<Object?> get props => <Object?>[now, timers, savedTimes];
}

/// Junta los temporizadores guardados, lo que suena en Android y la hora, y
/// avisa de cada cambio y de cada tic ([tick]).
///
/// Cuando un temporizador llega a su hora de fin con la app abierta (o
/// Android empieza a sonarlo) publica `TimerFinished` una sola vez. Suena
/// por el `AlarmScheduler`, que también lo hace con la app cerrada; si
/// Android no deja programar alarmas exactas y hay [fallbackPlayer], suena por
/// él mientras la app esté abierta, hasta que no queda ninguno terminado.
///
/// Si uno terminado deja de sonar sin pasar por la app (el botón de la
/// notificación), lo quita como «Detener». Lo que la app detiene o alarga ya
/// no está terminado cuando deja de sonar, y no se toca.
///
/// Es la capacidad `ActiveTimersQuery` que el plugin publica a los demás.
class KitchenTimerService implements ActiveTimersQuery {
  KitchenTimerService({
    required KitchenTimerRepository repository,
    required AlarmScheduler scheduler,
    required Clock clock,
    required EventBus events,
    AudioPlayback? fallbackPlayer,
  }) : _repository = repository,
       _scheduler = scheduler,
       _clock = clock,
       _events = events,
       _fallbackPlayer = fallbackPlayer,
       _current = KitchenSnapshot(now: clock.nowUtc());

  final KitchenTimerRepository _repository;
  final AlarmScheduler _scheduler;
  final Clock _clock;
  final EventBus _events;
  final AudioPlayback? _fallbackPlayer;
  final StreamController<KitchenSnapshot> _changes =
      StreamController<KitchenSnapshot>.broadcast();
  final List<StreamSubscription<Object?>> _subscriptions =
      <StreamSubscription<Object?>>[];

  /// Los terminados ya anunciados, por id y hora de fin: «+1 min» lo vuelve
  /// a anunciar al terminar otra vez.
  final Set<String> _announced = <String>{};
  bool _fallbackRinging = false;

  /// Lo que sonaba en la emisión anterior de `watchRinging`, por id del
  /// temporizador.
  Set<String> _ringingIds = <String>{};
  KitchenSnapshot _current;

  KitchenSnapshot get current => _current;

  /// Cada cambio de [current], también cada tic.
  Stream<KitchenSnapshot> get changes => _changes.stream;

  /// Lee lo guardado y se suscribe a los cambios. Los que ya terminaron
  /// mientras la app estaba cerrada no se anuncian (sonaron en su momento).
  /// Sin `first` sobre los streams: en testWidgets la cancelación no termina.
  Future<void> start() async {
    _current = KitchenSnapshot(
      now: _clock.nowUtc(),
      timers: await _repository.getTimers(),
      savedTimes: await _repository.getSavedTimes(),
    );
    _announced.addAll(_current.finished.map(_keyOf));
    _subscriptions
      ..add(
        _repository.watchTimers().listen(
          (List<KitchenTimer> timers) => _update(timers: timers),
        ),
      )
      ..add(
        _repository.watchSavedTimes().listen(
          (List<SavedTime> saved) => _update(savedTimes: saved),
        ),
      )
      ..add(_scheduler.watchRinging().listen(_onRinging));
  }

  /// Recalcula con la hora de ahora: las cuentas atrás y los que terminan.
  void tick() => _update();

  void _onRinging(List<ScheduledAlarm> ringing) {
    final Set<String> ringingIds = <String>{
      for (final ScheduledAlarm alarm in ringing)
        ?KitchenScheduleIds.timerIdOf(alarm.id),
    };
    for (final String id in _ringingIds.difference(ringingIds)) {
      unawaited(_removeIfStillFinished(id));
    }
    _ringingIds = ringingIds;
    _update();
    for (final KitchenTimer timer in _current.timers) {
      if (ringingIds.contains(timer.id) && !timer.isPaused) {
        _announce(timer);
      }
    }
  }

  Future<void> _removeIfStillFinished(String id) async {
    final KitchenTimer? timer = await _repository.getTimer(id);
    if (timer != null &&
        timer.status(_clock.nowUtc()) == KitchenTimerStatus.finished) {
      await _repository.deleteTimer(id);
    }
  }

  void _update({List<KitchenTimer>? timers, List<SavedTime>? savedTimes}) {
    final KitchenSnapshot next = _current.copyWith(
      now: _clock.nowUtc(),
      timers: timers,
      savedTimes: savedTimes,
    );
    final List<KitchenTimer> finished = next.finished;
    for (final KitchenTimer timer in finished) {
      _announce(timer);
    }
    if (finished.isEmpty) {
      _stopFallback();
    }
    if (next == _current) {
      return;
    }
    _current = next;
    if (!_changes.isClosed) {
      _changes.add(next);
    }
  }

  static String _keyOf(KitchenTimer timer) =>
      '${timer.id}@${timer.endsAt?.toIso8601String()}';

  void _announce(KitchenTimer timer) {
    if (!_announced.add(_keyOf(timer))) {
      return;
    }
    _events.publish(
      TimerFinished(
        timerId: timer.id,
        name: timer.name,
        finishedAt: timer.endsAt!,
      ),
    );
    unawaited(_ringFallback());
  }

  /// Suena por la app si Android no puede: sin alarmas exactas no sonaría a
  /// su hora.
  Future<void> _ringFallback() async {
    final AudioPlayback? player = _fallbackPlayer;
    if (player == null ||
        _fallbackRinging ||
        (await _scheduler.permissions()).canRing) {
      return;
    }
    _fallbackRinging = true;
    try {
      await player.play(KitchenSound.track);
    } on AudioPlaybackException {
      _fallbackRinging = false;
    }
  }

  void _stopFallback() {
    final AudioPlayback? player = _fallbackPlayer;
    if (player == null || !_fallbackRinging) {
      return;
    }
    _fallbackRinging = false;
    unawaited(player.stop());
  }

  @override
  Stream<List<ActiveTimer>> watchActiveTimers() {
    final List<StreamSubscription<Object?>> subscriptions =
        <StreamSubscription<Object?>>[];
    List<ActiveTimer>? last;
    late final StreamController<List<ActiveTimer>> controller;
    void emit(KitchenSnapshot snapshot) {
      final List<ActiveTimer> timers = snapshot.timers.map(_toActive).toList();
      if (!_sameTimers(last, timers)) {
        last = timers;
        controller.add(timers);
      }
    }

    controller = StreamController<List<ActiveTimer>>(
      onListen: () {
        emit(_current);
        subscriptions.add(
          _changes.stream.listen(emit, onDone: controller.close),
        );
      },
      // No devuelve el futuro de cancel(): `first` lo esperaría y, con el
      // reloj simulado de testWidgets, no se completa.
      onCancel: () {
        for (final StreamSubscription<Object?> subscription in subscriptions) {
          unawaited(subscription.cancel());
        }
      },
    );
    return controller.stream;
  }

  static bool _sameTimers(List<ActiveTimer>? a, List<ActiveTimer> b) =>
      a != null &&
      a.length == b.length &&
      Iterable<int>.generate(a.length).every((int i) => a[i] == b[i]);

  static ActiveTimer _toActive(KitchenTimer timer) => ActiveTimer(
    timerId: timer.id,
    name: timer.name,
    duration: timer.duration,
    endsAt: timer.endsAt,
    pausedRemaining: timer.pausedRemaining,
  );

  /// Sin esperar a las cancelaciones: con el reloj simulado de testWidgets no
  /// terminan.
  void dispose() {
    _stopFallback();
    for (final StreamSubscription<Object?> subscription in _subscriptions) {
      unawaited(subscription.cancel());
    }
    _subscriptions.clear();
    unawaited(_changes.close());
  }
}
