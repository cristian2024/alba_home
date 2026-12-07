import 'package:wall_clock/wall_clock.dart';

import 'domain/kitchen_timer_service.dart';
import 'domain/use_cases/kitchen_timer_use_cases.dart';

/// Todo lo que necesitan las pantallas de la cocina. El plugin lo registra en
/// su scope de `core_di` durante `initialize()`.
class KitchenTimerDependencies {
  const KitchenTimerDependencies({
    required this.service,
    required this.wallClock,
    required this.start,
    required this.startSaved,
    required this.pause,
    required this.resume,
    required this.addMinute,
    required this.remove,
    required this.removeFinished,
    required this.restore,
    required this.editSaved,
    required this.deleteSaved,
  });

  final KitchenTimerService service;
  final WallClock wallClock;
  final StartTimer start;
  final StartSavedTime startSaved;
  final PauseTimer pause;
  final ResumeTimer resume;
  final AddMinute addMinute;
  final RemoveTimer remove;
  final RemoveFinishedTimers removeFinished;
  final RestoreTimer restore;
  final EditSavedTime editSaved;
  final DeleteSavedTime deleteSaved;
}
