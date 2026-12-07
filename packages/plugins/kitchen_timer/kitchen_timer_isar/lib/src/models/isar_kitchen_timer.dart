import 'package:storage_isar/adapter.dart';

part 'isar_kitchen_timer.g.dart';

/// Un temporizador de cocina en Isar.
@collection
class IsarKitchenTimer {
  Id isarId = Isar.autoIncrement;

  @Index(unique: true, replace: true)
  late String id; // UUID v4

  late String name;
  late int durationMicros;

  /// En marcha: la hora de fin (UTC). `null` en pausa.
  DateTime? endsAt;

  /// En pausa: lo que quedaba, en microsegundos. `null` en marcha.
  int? pausedRemainingMicros;

  @Index()
  late DateTime createdAt;
}
