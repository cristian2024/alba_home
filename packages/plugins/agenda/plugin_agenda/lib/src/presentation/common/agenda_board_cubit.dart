import 'dart:async';

import 'package:bloc/bloc.dart';

import '../../agenda_dependencies.dart';
import '../../domain/agenda_board.dart';

/// Sigue la agenda para las pantallas (la lista y el aviso). Las acciones van
/// directas al servicio.
class AgendaBoardCubit extends Cubit<AgendaBoard> {
  AgendaBoardCubit(this.dependencies) : super(dependencies.service.current) {
    _subscription = dependencies.service.changes.listen(emit);
  }

  final AgendaDependencies dependencies;
  late final StreamSubscription<AgendaBoard> _subscription;

  @override
  Future<void> close() {
    // Sin esperarla: con el reloj simulado de testWidgets no termina.
    unawaited(_subscription.cancel());
    return super.close();
  }
}
