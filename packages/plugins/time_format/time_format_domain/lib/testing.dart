/// Tests de contrato de [TimeFormatRepository] y una implementación en
/// memoria.
library;

import 'src/time_format_repository.dart';
import 'package:time_format/time_format.dart';

export 'src/testing/time_format_repository_contract.dart';

/// [TimeFormatRepository] en memoria, para tests y apps de ejemplo.
class InMemoryTimeFormatRepository implements TimeFormatRepository {
  InMemoryTimeFormatRepository([this._format]);

  TimeFormat? _format;

  @override
  Future<TimeFormat?> get() async => _format;

  @override
  Future<void> save(TimeFormat format) async => _format = format;
}
