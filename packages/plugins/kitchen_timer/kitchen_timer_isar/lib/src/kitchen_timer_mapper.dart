import 'package:kitchen_timer_domain/kitchen_timer_domain.dart';

import 'models/isar_kitchen_timer.dart';
import 'models/isar_saved_time.dart';

/// Conversión entre el dominio y los modelos Isar. Las fechas vuelven en UTC.
abstract final class KitchenTimerMapper {
  static IsarKitchenTimer toIsar(KitchenTimer timer) => IsarKitchenTimer()
    ..id = timer.id
    ..name = timer.name
    ..durationMicros = timer.duration.inMicroseconds
    ..endsAt = timer.endsAt?.toUtc()
    ..pausedRemainingMicros = timer.pausedRemaining?.inMicroseconds
    ..createdAt = timer.createdAt.toUtc();

  static KitchenTimer fromIsar(IsarKitchenTimer model) {
    final int? pausedMicros = model.pausedRemainingMicros;
    final Duration duration = Duration(microseconds: model.durationMicros);
    if (pausedMicros != null) {
      return KitchenTimer.paused(
        id: model.id,
        name: model.name,
        duration: duration,
        pausedRemaining: Duration(microseconds: pausedMicros),
        createdAt: model.createdAt.toUtc(),
      );
    }
    return KitchenTimer.running(
      id: model.id,
      name: model.name,
      duration: duration,
      endsAt: model.endsAt!.toUtc(),
      createdAt: model.createdAt.toUtc(),
    );
  }

  static IsarSavedTime savedToIsar(SavedTime time) => IsarSavedTime()
    ..id = time.id
    ..name = time.name
    ..durationMicros = time.duration.inMicroseconds
    ..lastUsedAt = time.lastUsedAt.toUtc();

  static SavedTime savedFromIsar(IsarSavedTime model) => SavedTime(
        id: model.id,
        name: model.name,
        duration: Duration(microseconds: model.durationMicros),
        lastUsedAt: model.lastUsedAt.toUtc(),
      );
}
