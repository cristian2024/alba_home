import 'package:time_format/time_format.dart';

/// Dónde se guarda el formato de hora que eligió el usuario en Ajustes (11.1).
/// Toda implementación pasa `timeFormatRepositoryContract` de
/// `package:time_format_domain/testing.dart`.
abstract interface class TimeFormatRepository {
  /// El formato elegido, o `null` si aún no eligió ninguno.
  Future<TimeFormat?> get();

  Future<void> save(TimeFormat format);
}
