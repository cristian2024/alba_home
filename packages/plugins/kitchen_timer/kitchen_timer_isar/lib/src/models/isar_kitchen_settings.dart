import 'package:storage_isar/adapter.dart';

part 'isar_kitchen_settings.g.dart';

/// Ajustes de la cocina en Isar: una sola fila, con id [singletonId].
@collection
class IsarKitchenSettings {
  static const int singletonId = 1;

  Id isarId = singletonId;

  /// Si ya se pusieron los tiempos guardados de fábrica.
  bool savedTimesSeeded = false;
}
