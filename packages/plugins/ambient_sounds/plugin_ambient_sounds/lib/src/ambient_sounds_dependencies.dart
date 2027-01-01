import 'package:wall_clock/wall_clock.dart';

import 'domain/ambient_sounds_service.dart';

/// Todo lo que necesitan las pantallas de los sonidos. El plugin lo registra
/// en su scope de `core_di` durante `initialize()`.
class AmbientSoundsDependencies {
  const AmbientSoundsDependencies({
    required this.service,
    required this.wallClock,
  });

  final AmbientSoundsService service;
  final WallClock wallClock;
}
