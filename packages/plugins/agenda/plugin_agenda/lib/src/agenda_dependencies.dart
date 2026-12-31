import 'package:core_utils/core_utils.dart';
import 'package:wall_clock/wall_clock.dart';

import 'domain/agenda_editor.dart';
import 'domain/agenda_service.dart';

/// Todo lo que necesitan las pantallas de la agenda. El plugin lo registra en
/// su scope de `core_di` durante `initialize()`.
class AgendaDependencies {
  const AgendaDependencies({
    required this.service,
    required this.editor,
    required this.clock,
    required this.wallClock,
  });

  final AgendaService service;
  final AgendaEditor editor;
  final Clock clock;
  final WallClock wallClock;
}
