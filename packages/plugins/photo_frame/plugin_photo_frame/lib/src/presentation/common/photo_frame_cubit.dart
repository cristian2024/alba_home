import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:photo_frame_domain/photo_frame_domain.dart';

import '../../domain/photo_frame_service.dart';

/// El estado de las fotos para las pantallas, y sus acciones.
class PhotoFrameCubit extends Cubit<PhotoFrameSnapshot> {
  PhotoFrameCubit(this._service) : super(_service.current) {
    _subscription = _service.changes.listen(_onChange);
  }

  final PhotoFrameService _service;
  StreamSubscription<PhotoFrameSnapshot>? _subscription;

  void _onChange(PhotoFrameSnapshot snapshot) {
    if (!isClosed) {
      emit(snapshot);
    }
  }

  void setInterval(PhotoInterval interval) => unawaited(_service.setInterval(interval));

  void setOrder(PhotoOrder order) => unawaited(_service.setOrder(order));

  void setShowPhotos(bool show) => unawaited(_service.setShowPhotos(show));

  void requestAccess() => unawaited(_service.requestAccess());

  void refreshAccess() => unawaited(_service.refreshAccess());

  @override
  Future<void> close() {
    // Sin esperar: con el reloj simulado de testWidgets no termina.
    unawaited(_subscription?.cancel());
    return super.close();
  }
}
