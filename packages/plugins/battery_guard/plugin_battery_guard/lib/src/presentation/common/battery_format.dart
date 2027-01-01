import 'package:battery_guard_domain/battery_guard_domain.dart';
import 'package:time_format/time_format.dart';
import 'package:wall_clock/wall_clock.dart';

import '../../i18n/strings.g.dart';

/// Textos de la batería a partir de niveles, grados y horas.
abstract final class BatteryFormat {
  static TimeFormatter get _formatter =>
      TimeFormatCoordinator.instance.formatter;

  /// «22 %» (en inglés, «22%»).
  static String percent(int value) =>
      batteryStrings.battery.percent(value: value);

  /// «43 °C», redondeado al grado.
  static String celsius(num value) =>
      batteryStrings.battery.celsius(value: value.round());

  /// La hora local de [utc], sin cero delante: «6:30».
  static String time(DateTime utc, WallClock wallClock) {
    final DateTime local = wallClock.toLocal(utc);
    return _formatter.text(local.hour, local.minute);
  }

  /// Como [time], con su artículo, para las frases: «las 6:30», «la 1:30».
  static String clock(DateTime utc, WallClock wallClock) {
    final DateTime local = wallClock.toLocal(utc);
    return _clock(local.hour, local.minute);
  }

  /// Con su artículo, para las frases: «las 6:30», «la 1:30 p. m.».
  static String _clock(int hour, int minute) {
    final BatteryTranslations$battery$clockTime$es clockStrings =
        batteryStrings.battery.clockTime;
    final String time = _formatter.text(hour, minute);
    return _formatter.isSingular(hour)
        ? clockStrings.oneOClock(time: time)
        : clockStrings.anyOther(time: time);
  }

  /// El texto de la batería crítica: la alarma que no sonará (o que el
  /// teléfono se apaga) y, si aún no se ha llegado, el recordatorio al 3 %.
  static String criticalMessage({
    required int level,
    required String? alarmTime,
  }) {
    final BatteryTranslations$battery$critical$es strings =
        batteryStrings.battery.critical;
    final String main = alarmTime == null
        ? strings.noAlarm
        : strings.withAlarm(time: alarmTime);
    if (level <= BatteryThresholds.criticalReminder) {
      return main;
    }
    return '$main ${strings.reminder(level: percent(BatteryThresholds.criticalReminder))}';
  }
}
