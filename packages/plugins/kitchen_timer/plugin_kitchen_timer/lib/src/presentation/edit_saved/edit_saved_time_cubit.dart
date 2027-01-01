import 'package:bloc/bloc.dart';
import 'package:equatable/equatable.dart';
import 'package:kitchen_timer_domain/kitchen_timer_domain.dart';

import '../../kitchen_timer_dependencies.dart';
import '../common/kitchen_duration_wheels.dart';

/// Lo que se está cambiando en «Editar tiempo».
class EditSavedTimeState extends Equatable {
  const EditSavedTimeState({
    required this.minutes,
    required this.seconds,
    required this.name,
    this.missing = false,
  });

  /// Ya no existe ese tiempo guardado (se borró en otro sitio).
  const EditSavedTimeState.missing()
    : this(minutes: 0, seconds: 0, name: '', missing: true);

  /// De 0 a [KitchenDurationWheels.maxMinutes].
  final int minutes;

  /// De 0 a 59.
  final int seconds;
  final String name;
  final bool missing;

  Duration get duration => Duration(minutes: minutes, seconds: seconds);

  /// Un tiempo guardado necesita nombre y algo de tiempo.
  bool get canSave =>
      !missing && name.trim().isNotEmpty && duration > Duration.zero;

  EditSavedTimeState copyWith({int? minutes, int? seconds, String? name}) =>
      EditSavedTimeState(
        minutes: minutes ?? this.minutes,
        seconds: seconds ?? this.seconds,
        name: name ?? this.name,
        missing: missing,
      );

  @override
  List<Object?> get props => <Object?>[minutes, seconds, name, missing];
}

/// «Editar tiempo»: cambia el nombre y la duración de un tiempo guardado, o
/// lo borra.
class EditSavedTimeCubit extends Cubit<EditSavedTimeState> {
  EditSavedTimeCubit(this._dependencies, this._id)
    : super(_initial(_dependencies, _id));

  final KitchenTimerDependencies _dependencies;
  final String _id;

  static EditSavedTimeState _initial(
    KitchenTimerDependencies dependencies,
    String id,
  ) {
    final SavedTime? time = dependencies.service.current.savedTimes
        .where((SavedTime time) => time.id == id)
        .firstOrNull;
    if (time == null) {
      return const EditSavedTimeState.missing();
    }
    return EditSavedTimeState(
      minutes: time.duration.inMinutes.clamp(
        0,
        KitchenDurationWheels.maxMinutes,
      ),
      seconds: time.duration.inSeconds % 60,
      name: time.name,
    );
  }

  void setMinutes(int minutes) => emit(
    state.copyWith(minutes: minutes.clamp(0, KitchenDurationWheels.maxMinutes)),
  );

  void setSeconds(int seconds) =>
      emit(state.copyWith(seconds: seconds.clamp(0, 59)));

  void setName(String name) => emit(state.copyWith(name: name.trim()));

  /// Guarda los cambios. Devuelve `false` si falta nombre o tiempo, o si el
  /// tiempo guardado ya no existe.
  Future<bool> save() async {
    if (!state.canSave) {
      return false;
    }
    return _dependencies.editSaved(
      _id,
      name: state.name,
      duration: state.duration,
    );
  }

  Future<void> delete() => _dependencies.deleteSaved(_id);
}
