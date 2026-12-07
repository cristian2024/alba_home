import 'package:storage_isar/adapter.dart';

part 'isar_saved_time.g.dart';

/// Un tiempo guardado de cocina en Isar.
@collection
class IsarSavedTime {
  Id isarId = Isar.autoIncrement;

  @Index(unique: true, replace: true)
  late String id; // UUID v4

  late String name;
  late int durationMicros;

  @Index()
  late DateTime lastUsedAt;
}
