import 'package:ambient_sounds_domain/ambient_sounds_domain.dart';
import 'package:time_format/time_format.dart';
import 'package:wall_clock/wall_clock.dart';

import '../../i18n/strings.g.dart';

/// Horas y duraciones de los sonidos.
abstract final class SoundsFormat {
  static TimeFormatter get _formatter =>
      TimeFormatCoordinator.instance.formatter;

  /// La hora local de [utc] con su artículo: «las 23:45», «la 1:30 p. m.».
  static String clock(DateTime utc, WallClock wallClock) {
    final DateTime local = wallClock.toLocal(utc);
    return _clock(local.hour, local.minute);
  }

  /// Con su artículo, para las frases: «las 6:30», «la 1:30 p. m.».
  static String _clock(int hour, int minute) {
    final SoundsTranslations$sounds$clockTime$es clockStrings =
        soundsStrings.sounds.clockTime;
    final String time = _formatter.text(hour, minute);
    return _formatter.isSingular(hour)
        ? clockStrings.oneOClock(time: time)
        : clockStrings.anyOther(time: time);
  }

  /// Lo que falta, redondeado al minuto hacia arriba: «28 min», «1 h 15» o
  /// «2 h».
  static String left(Duration remaining) {
    final SoundsTranslations$sounds$block$es block = soundsStrings.sounds.block;
    final int minutes =
        (remaining.inSeconds + Duration.secondsPerMinute - 1) ~/
        Duration.secondsPerMinute;
    if (minutes < Duration.minutesPerHour) {
      return block.minutes(minutes: minutes);
    }
    final int hours = minutes ~/ Duration.minutesPerHour;
    final int rest = minutes % Duration.minutesPerHour;
    return rest == 0
        ? block.hours(hours: hours)
        : block.hoursMinutes(
            hours: hours,
            minutes: rest.toString().padLeft(2, '0'),
          );
  }

  /// La etiqueta de una opción de 04.3.
  static String option(SleepTimerOption option) {
    final SoundsTranslations$sounds$timer$es timer = soundsStrings.sounds.timer;
    return switch (option) {
      SleepTimerOption.minutes15 => timer.minutes15,
      SleepTimerOption.minutes30 => timer.minutes30,
      SleepTimerOption.minutes45 => timer.minutes45,
      SleepTimerOption.hour1 => timer.hour1,
      SleepTimerOption.hours2 => timer.hours2,
      SleepTimerOption.never => timer.never,
    };
  }
}
