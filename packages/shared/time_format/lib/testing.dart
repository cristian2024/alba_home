/// Formatos de muestra para los tests de quien escribe horas.
library;

import 'package:test/scaffolding.dart';

import 'time_format.dart';

/// [TimeFormatter] de ejemplo.
abstract final class TimeFormatterSamples {
  /// 12 horas en español: «6:30 p. m.».
  static const TimeFormatter spanish12 = TimeFormatter(
    format: TimeFormat.hours12,
    am: 'a. m.',
    pm: 'p. m.',
  );
}

/// Pone las 12 horas en [TimeFormatCoordinator.instance] hasta que acabe el
/// test.
void useHours12() {
  TimeFormatCoordinator.instance.formatter = TimeFormatterSamples.spanish12;
  addTearDown(
    () => TimeFormatCoordinator.instance.formatter = TimeFormatter.hours24,
  );
}
