import 'package:core_battery/core_battery.dart';

/// Aprende cuánto baja la batería por hora mientras está desenchufada.
///
/// Guarda la primera lectura de cada tramo sin cargador y la última, y da la
/// pendiente cuando hay datos suficientes: al menos [minSpan] y
/// [minDrop] puntos de diferencia. Hasta entonces, [defaultRate] (pantalla
/// siempre encendida). Enchufar empieza un tramo nuevo, pero recuerda la
/// última pendiente aprendida.
class DischargeTracker {
  DischargeTracker({this.defaultRate = 5, this.minSpan = const Duration(minutes: 30), this.minDrop = 2});

  /// Porcentaje por hora hasta tener datos.
  final double defaultRate;
  final Duration minSpan;
  final int minDrop;

  ({DateTime at, int level})? _start;
  ({DateTime at, int level})? _last;
  double? _learned;

  /// Porcentaje que baja por hora.
  double get ratePerHour => _current ?? _learned ?? defaultRate;

  double? get _current {
    final ({DateTime at, int level})? start = _start;
    final ({DateTime at, int level})? last = _last;
    if (start == null || last == null) {
      return null;
    }
    final Duration span = last.at.difference(start.at);
    final int drop = start.level - last.level;
    if (span < minSpan || drop < minDrop) {
      return null;
    }
    return drop / (span.inSeconds / Duration.secondsPerHour);
  }

  /// Anota una lectura tomada en [at] (UTC).
  void record(BatteryStatus status, DateTime at) {
    if (status.isPluggedIn) {
      _learned = _current ?? _learned;
      _start = null;
      _last = null;
      return;
    }
    final ({DateTime at, int level})? start = _start;
    if (start == null || status.level > start.level) {
      _start = (at: at.toUtc(), level: status.level);
    }
    _last = (at: at.toUtc(), level: status.level);
  }

  /// El nivel estimado dentro de [duration].
  double levelAfter(int level, Duration duration) =>
      level - ratePerHour * duration.inSeconds / Duration.secondsPerHour;
}
