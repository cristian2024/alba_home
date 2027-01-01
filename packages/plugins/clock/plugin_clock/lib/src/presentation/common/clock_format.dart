import 'package:clock_domain/clock_domain.dart';
import 'package:design_system/design_system.dart';
import 'package:time_format/time_format.dart';

import '../../i18n/strings.g.dart';

/// Textos del reloj a partir de fechas y horas.
abstract final class ClockFormat {
  /// Entre la fecha y «p. m.» en el reloj.
  static const String separator = ' · ';

  static TimeFormatter get _formatter =>
      TimeFormatCoordinator.instance.formatter;

  /// «a. m.» y «p. m.» para las ruedas; `null` con 24 horas.
  static AppDayPeriodLabels? get dayPeriods =>
      _formatter.uses12Hours ? (am: _formatter.am, pm: _formatter.pm) : null;

  /// La hora del reloj, con dos cifras: «07:41». Con 12 horas, sin cero y con
  /// el periodo aparte: «7:41» y «a. m.».
  static TimeText clock(DateTime local) =>
      _formatter.time(local.hour, local.minute, padded: true);

  /// Una hora de bloque, sin cero delante: «6:30», «22:30», «10:30 p. m.».
  static String short(DateTime local) =>
      _formatter.text(local.hour, local.minute);

  /// Con su artículo: «las 22:30», «la 1:30 p. m.».
  static String withArticle(DateTime local) {
    final ClockTranslations$clock$clockTime$es clockTimeStrings =
        clockStrings.clock.clockTime;
    final String time = short(local);
    return _formatter.isSingular(local.hour)
        ? clockTimeStrings.oneOClock(time: time)
        : clockTimeStrings.anyOther(time: time);
  }

  /// «Son las 7:41», «Es la 1:30 p. m.».
  static String now(DateTime local) {
    final ClockTranslations$clock$now$es nowStrings = clockStrings.clock.now;
    final String time = clock(local).full;
    return _formatter.isSingular(local.hour)
        ? nowStrings.oneOClock(time: time)
        : nowStrings.anyOther(time: time);
  }

  /// El valor de un bloque con «p. m.» aparte, si es una hora de 12 horas.
  static TimeText blockValue(String label) => _formatter.split(label);

  /// «miércoles, 18 de noviembre».
  static String date(DateTime local) {
    final ClockTranslations$clock$es strings = clockStrings.clock;
    return strings.date(
      weekday: strings.weekdays[local.weekday - 1],
      day: local.day,
      month: strings.months[local.month - 1],
    );
  }

  /// Una [LocalTime] como «22:30» o «10:30 p. m.».
  static String localTime(LocalTime time) =>
      _formatter.text(time.hour, time.minute);
}
