import 'dart:async';

import 'time_formatter.dart';

/// El formato de hora actual de la app y sus cambios.
///
/// Es global por lo mismo que los textos de slang: lo leen los textos de todos
/// los plugins. Lo cambia un solo sitio (el plugin del formato de hora) y cada
/// plugin escucha [changes] igual que el idioma.
class TimeFormatCoordinator {
  TimeFormatCoordinator([this._formatter = TimeFormatter.hours24]);

  static final TimeFormatCoordinator instance = TimeFormatCoordinator();

  final StreamController<TimeFormatter> _changes =
      StreamController<TimeFormatter>.broadcast(sync: true);
  TimeFormatter _formatter;

  TimeFormatter get formatter => _formatter;

  /// Emite solo cuando cambia, no al suscribirse.
  Stream<TimeFormatter> get changes => _changes.stream;

  set formatter(TimeFormatter value) {
    if (value != _formatter) {
      _formatter = value;
      _changes.add(value);
    }
  }
}
