import 'package:core_events/core_events.dart';

/// Un temporizador de cocina llegó a su hora de fin.
class TimerFinished extends CrossPluginEvent {
  TimerFinished({required this.timerId, required this.name, required DateTime finishedAt})
      : super(emittedAt: finishedAt);

  final String timerId;

  /// Nombre que le puso el usuario; puede estar vacío.
  final String name;

  DateTime get finishedAt => emittedAt;
}
