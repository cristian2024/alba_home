import 'package:storage_isar/adapter.dart';

part 'isar_battery_thresholds.g.dart';

/// Los umbrales de batería. Solo hay una fila, con [isarId] fijo.
@collection
class IsarBatteryThresholds {
  static const int singletonId = 1;

  Id isarId = singletonId;

  late int low;
  late int high;
  late int temperature;
}
