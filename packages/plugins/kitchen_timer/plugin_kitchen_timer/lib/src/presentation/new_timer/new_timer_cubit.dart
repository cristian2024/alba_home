import 'dart:async';

import 'package:bloc/bloc.dart';
import 'package:equatable/equatable.dart';
import 'package:kitchen_timer_domain/kitchen_timer_domain.dart';

import '../../domain/kitchen_timer_service.dart';
import '../../kitchen_timer_dependencies.dart';
import '../common/kitchen_duration_wheels.dart';

/// Lo que se está eligiendo en «Nuevo temporizador» (05.3).
class NewTimerState extends Equatable {
  const NewTimerState({
    required this.minutes,
    required this.seconds,
    this.name = '',
    this.savedTimes = const <SavedTime>[],
  });

  /// De 0 a [NewTimerCubit.maxMinutes].
  final int minutes;

  /// De 0 a 59.
  final int seconds;
  final String name;

  /// Los tiempos guardados, del más reciente al más antiguo.
  final List<SavedTime> savedTimes;

  Duration get duration => Duration(minutes: minutes, seconds: seconds);

  bool get canStart => duration > Duration.zero;

  /// Si la ficha de [time] es lo elegido ahora: mismo nombre y mismo tiempo.
  bool isSelected(SavedTime time) =>
      time.isNamed(name) && time.duration == duration;

  NewTimerState copyWith({
    int? minutes,
    int? seconds,
    String? name,
    List<SavedTime>? savedTimes,
  }) => NewTimerState(
    minutes: minutes ?? this.minutes,
    seconds: seconds ?? this.seconds,
    name: name ?? this.name,
    savedTimes: savedTimes ?? this.savedTimes,
  );

  @override
  List<Object?> get props => <Object?>[minutes, seconds, name, savedTimes];
}

/// «Nuevo temporizador»: ruedas, nombre y tiempos guardados. Empieza con el
/// tiempo guardado más reciente ya elegido, como en 05.3.
class NewTimerCubit extends Cubit<NewTimerState> {
  NewTimerCubit(this._dependencies)
    : super(_initial(_dependencies.service.current.savedTimes)) {
    _subscription = _dependencies.service.changes.listen((
      KitchenSnapshot snapshot,
    ) {
      if (snapshot.savedTimes != state.savedTimes) {
        emit(state.copyWith(savedTimes: snapshot.savedTimes));
      }
    });
  }

  /// Lo más que da la rueda de minutos.
  static const int maxMinutes = KitchenDurationWheels.maxMinutes;

  /// Sin tiempos guardados: 5 minutos sin nombre.
  static const Duration fallback = Duration(minutes: 5);

  final KitchenTimerDependencies _dependencies;
  late final StreamSubscription<KitchenSnapshot> _subscription;

  static NewTimerState _initial(List<SavedTime> saved) {
    final SavedTime? latest = saved.firstOrNull;
    final Duration duration = latest?.duration ?? fallback;
    return NewTimerState(
      minutes: duration.inMinutes.clamp(0, maxMinutes),
      seconds: duration.inSeconds % 60,
      name: latest?.name ?? '',
      savedTimes: saved,
    );
  }

  void setMinutes(int minutes) =>
      emit(state.copyWith(minutes: minutes.clamp(0, maxMinutes)));

  void setSeconds(int seconds) =>
      emit(state.copyWith(seconds: seconds.clamp(0, 59)));

  void setName(String name) => emit(state.copyWith(name: name.trim()));

  /// Pone en las ruedas y en el nombre el tiempo guardado [time].
  void choose(SavedTime time) => emit(
    state.copyWith(
      minutes: time.duration.inMinutes.clamp(0, maxMinutes),
      seconds: time.duration.inSeconds % 60,
      name: time.name,
    ),
  );

  /// Empieza el temporizador. Devuelve `false` si está a cero.
  Future<bool> start() async {
    if (!state.canStart) {
      return false;
    }
    await _dependencies.start(name: state.name, duration: state.duration);
    return true;
  }

  @override
  Future<void> close() {
    unawaited(_subscription.cancel());
    return super.close();
  }
}
