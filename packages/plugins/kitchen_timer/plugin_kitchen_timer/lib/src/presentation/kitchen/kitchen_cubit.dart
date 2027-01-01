import 'dart:async';

import 'package:bloc/bloc.dart';
import 'package:equatable/equatable.dart';
import 'package:kitchen_timer_domain/kitchen_timer_domain.dart';

import '../../domain/kitchen_timer_service.dart';
import '../../kitchen_timer_dependencies.dart';

/// Un temporizador recién detenido, que aún se puede deshacer.
class StoppedTimer extends Equatable {
  const StoppedTimer({required this.timer, required this.stoppedAt});

  final KitchenTimer timer;

  /// En UTC.
  final DateTime stoppedAt;

  @override
  List<Object?> get props => <Object?>[timer, stoppedAt];
}

/// Lo que ven las pantallas de la cocina.
class KitchenViewState extends Equatable {
  const KitchenViewState({
    required this.snapshot,
    this.stopped = const <StoppedTimer>[],
  });

  final KitchenSnapshot snapshot;

  /// Los detenidos que aún se pueden deshacer (5 s), en orden.
  final List<StoppedTimer> stopped;

  DateTime get now => snapshot.now;

  /// Las tarjetas: los temporizadores en marcha o en pausa y los detenidos
  /// (que siguen en su sitio mientras se pueden deshacer), por creación.
  List<KitchenTimer> get cards =>
      <KitchenTimer>[
        ...snapshot.active,
        for (final StoppedTimer stopped in stopped) stopped.timer,
      ]..sort((KitchenTimer a, KitchenTimer b) {
        final int byCreation = a.createdAt.compareTo(b.createdAt);
        return byCreation != 0 ? byCreation : a.id.compareTo(b.id);
      });

  StoppedTimer? stoppedOf(String timerId) {
    for (final StoppedTimer entry in stopped) {
      if (entry.timer.id == timerId) {
        return entry;
      }
    }
    return null;
  }

  @override
  List<Object?> get props => <Object?>[snapshot, stopped];
}

/// La cocina: los temporizadores con su cuenta atrás y lo que se hace con
/// ellos.
class KitchenCubit extends Cubit<KitchenViewState> {
  KitchenCubit(this._dependencies)
    : super(KitchenViewState(snapshot: _dependencies.service.current)) {
    _subscription = _dependencies.service.changes.listen(_onSnapshot);
  }

  /// Lo que dura «Deshacer» tras detener.
  static const Duration undoWindow = Duration(seconds: 5);

  final KitchenTimerDependencies _dependencies;
  late final StreamSubscription<KitchenSnapshot> _subscription;

  void _onSnapshot(KitchenSnapshot snapshot) => emit(
    KitchenViewState(
      snapshot: snapshot,
      stopped: <StoppedTimer>[
        for (final StoppedTimer entry in state.stopped)
          if (snapshot.now.difference(entry.stoppedAt) < undoWindow) entry,
      ],
    ),
  );

  /// Segundos que quedan para deshacer [entry] («5»).
  int undoSecondsLeft(StoppedTimer entry) {
    final Duration left = undoWindow - state.now.difference(entry.stoppedAt);
    return (left.inMilliseconds / 1000).ceil().clamp(0, undoWindow.inSeconds);
  }

  Future<void> start(SavedTime time) => _dependencies.startSaved(time);

  Future<void> pause(String id) => _dependencies.pause(id);

  Future<void> resume(String id) => _dependencies.resume(id);

  Future<void> addMinute(String id) => _dependencies.addMinute(id);

  /// Detiene [id] y lo guarda 5 s para poder deshacerlo.
  Future<void> stop(String id, {bool undoable = true}) async {
    final KitchenTimer? removed = await _dependencies.remove(id);
    if (removed == null || !undoable || isClosed) {
      return;
    }
    emit(
      KitchenViewState(
        snapshot: state.snapshot,
        stopped: <StoppedTimer>[
          ...state.stopped,
          StoppedTimer(timer: removed, stoppedAt: state.now),
        ],
      ),
    );
  }

  /// Vuelve a poner el detenido [id] tal como estaba.
  Future<void> undo(String id) async {
    final StoppedTimer? entry = state.stoppedOf(id);
    if (entry == null) {
      return;
    }
    emit(
      KitchenViewState(
        snapshot: state.snapshot,
        stopped: <StoppedTimer>[
          for (final StoppedTimer other in state.stopped)
            if (other.timer.id != id) other,
        ],
      ),
    );
    await _dependencies.restore(entry.timer);
  }

  /// Da por visto un terminado (✓ o «Detener»).
  Future<void> dismiss(String id) => _dependencies.remove(id);

  /// «Parar los dos»: da por vistos todos los terminados.
  Future<void> dismissAll() => _dependencies.removeFinished();

  /// Sin esperar a la cancelación: con el reloj simulado de testWidgets no
  /// termina.
  @override
  Future<void> close() {
    unawaited(_subscription.cancel());
    return super.close();
  }
}
