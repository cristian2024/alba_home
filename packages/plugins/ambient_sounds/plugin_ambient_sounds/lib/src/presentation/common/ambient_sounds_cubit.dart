import 'dart:async';

import 'package:ambient_sounds_domain/ambient_sounds_domain.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/ambient_sounds_service.dart';

/// El estado de los sonidos para las pantallas, y sus acciones.
class AmbientSoundsCubit extends Cubit<AmbientSoundsSnapshot> {
  AmbientSoundsCubit(this._service) : super(_service.current) {
    _subscription = _service.changes.listen(_onChange);
  }

  final AmbientSoundsService _service;
  StreamSubscription<AmbientSoundsSnapshot>? _subscription;

  void _onChange(AmbientSoundsSnapshot snapshot) {
    if (!isClosed) {
      emit(snapshot);
    }
  }

  void play(String soundId) => unawaited(_service.play(soundId));

  void togglePause() => unawaited(_service.togglePause());

  void retry() => unawaited(_service.retry());

  void changeVolume({required bool up}) =>
      unawaited(_service.changeVolume(up: up));

  void setTimer(SleepTimerOption timer) => unawaited(_service.setTimer(timer));

  @override
  Future<void> close() {
    // Sin esperar: con el reloj simulado de testWidgets no termina.
    unawaited(_subscription?.cancel());
    return super.close();
  }
}
