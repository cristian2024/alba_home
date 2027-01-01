import 'package:agenda_domain/agenda_domain.dart';
import 'package:core_utils/core_utils.dart';
import 'package:design_system/design_system.dart';
import 'package:time_format/time_format.dart';
import 'package:wall_clock/wall_clock.dart';

import '../../domain/agenda_board.dart';
import '../../i18n/strings.g.dart';
import 'agenda_limits.dart';

/// Textos de la agenda: horas, días, repeticiones y avisos, ya traducidos.
abstract final class AgendaFormat {
  static AgendaTranslations$agenda$es get _strings => agendaStrings.agenda;

  static TimeFormatter get _formatter =>
      TimeFormatCoordinator.instance.formatter;

  /// «a. m.» y «p. m.» para las ruedas; `null` con 24 horas.
  static AppDayPeriodLabels? get dayPeriods =>
      _formatter.uses12Hours ? (am: _formatter.am, pm: _formatter.pm) : null;

  /// «09:00», con cero delante, como en las filas y las ruedas. Con 12 horas,
  /// sin cero y con el periodo aparte.
  static TimeText digits(AgendaTime time) =>
      _formatter.time(time.hour, time.minute, padded: true);

  /// «9:00», sin cero delante, para los textos.
  static String short(AgendaTime time) =>
      _formatter.text(time.hour, time.minute);

  /// «las 9:00», «la 1:00».
  static String clock(AgendaTime time) {
    final AgendaTranslations$agenda$clockTime$es clockStrings =
        _strings.clockTime;
    return _formatter.isSingular(time.hour)
        ? clockStrings.oneOClock(time: short(time))
        : clockStrings.anyOther(time: short(time));
  }

  /// «a las 9:00».
  static String at(AgendaTime time) => _strings.at(time: clock(time));

  /// La hora local de [utc].
  static AgendaTime localTime(DateTime utc, WallClock wallClock) {
    final DateTime local = wallClock.toLocal(utc);
    return AgendaTime(local.hour, local.minute);
  }

  static String _capitalized(String text) =>
      text.isEmpty ? text : '${text[0].toUpperCase()}${text.substring(1)}';

  static String weekday(int weekday) =>
      agendaStrings['agenda.weekday.long.d$weekday'] as String;

  static String weekdayShort(int weekday) =>
      agendaStrings['agenda.weekday.short.d$weekday'] as String;

  static String _everyWeekday(int weekday) =>
      agendaStrings['agenda.weekday.every.d$weekday'] as String;

  static String month(int month) =>
      agendaStrings['agenda.month.m$month'] as String;

  /// «noviembre 2026».
  static String monthYear(DateTime day) =>
      _strings.day.month(month: month(day.month), year: day.year);

  /// «Hoy, miércoles 18», «Mañana, jueves 19», «Viernes 20 de noviembre»; con
  /// el año si no es el de [today].
  static String day(DateTime day, DateTime today) {
    final AgendaTranslations$agenda$day$es dayStrings = _strings.day;
    final String name = weekday(day.weekday);
    return _capitalized(switch (CalendarDay.relativeTo(day, today: today)) {
      RelativeDay.today => dayStrings.today(weekday: name, day: day.day),
      RelativeDay.tomorrow => dayStrings.tomorrow(weekday: name, day: day.day),
      _ => fullDate(day, today),
    });
  }

  /// «Viernes 20 de noviembre».
  static String fullDate(DateTime day, DateTime today) {
    final AgendaTranslations$agenda$day$es dayStrings = _strings.day;
    final String name = weekday(day.weekday);
    final String monthName = month(day.month);
    return _capitalized(
      day.year == today.year
          ? dayStrings.date(weekday: name, day: day.day, month: monthName)
          : dayStrings.dateYear(
              weekday: name,
              day: day.day,
              month: monthName,
              year: day.year,
            ),
    );
  }

  /// «miércoles 18».
  static String weekdayDay(DateTime day) =>
      _strings.day.weekdayDay(weekday: weekday(day.weekday), day: day.day);

  /// «18 de noviembre».
  static String dayMonth(DateTime day) =>
      _strings.day.dayMonth(day: day.day, month: month(day.month));

  /// Dentro de una frase: «hoy», «ayer», «el viernes» (en menos de una
  /// semana), «el 20 de diciembre».
  static String dayInSentence(DateTime day, DateTime today) {
    final AgendaTranslations$agenda$sentenceDay$es dayStrings =
        _strings.sentenceDay;
    final int distance = CalendarDay.daysBetween(today, day);
    return switch (distance) {
      -1 => dayStrings.yesterday,
      0 => dayStrings.today,
      1 => dayStrings.tomorrow,
      > 1 && < DateTime.daysPerWeek => dayStrings.weekday(
        weekday: weekday(day.weekday),
      ),
      _ => dayStrings.date(day: day.day, month: month(day.month)),
    };
  }

  /// «hoy a las 20:10», del instante [utc].
  static String momentInSentence(
    DateTime utc,
    DateTime today,
    WallClock wallClock,
  ) {
    final DateTime day = CalendarDay.of(wallClock.toLocal(utc));
    final String time = at(localTime(utc, wallClock));
    return '${dayInSentence(day, today)} $time';
  }

  /// «6 h 26 min», «1 h», «10 min» o «menos de 1 min». Redondea hacia arriba
  /// al minuto.
  static String duration(Duration duration) {
    final AgendaTranslations$agenda$duration$es durationStrings =
        _strings.duration;
    final int total = (duration.inSeconds / Duration.secondsPerMinute).ceil();
    if (total < 1) {
      return durationStrings.lessThanMinute;
    }
    final int hours = total ~/ Duration.minutesPerHour;
    final int minutes = total % Duration.minutesPerHour;
    if (hours == 0) {
      return durationStrings.minutes(minutes: minutes);
    }
    return minutes == 0
        ? durationStrings.hours(hours: hours)
        : durationStrings.hoursMinutes(hours: hours, minutes: minutes);
  }

  /// «lunes, martes y viernes».
  static String _joined(List<String> parts) {
    final AgendaTranslations$agenda$join$es joinStrings = _strings.join;
    return parts.length < 2
        ? parts.join()
        : joinStrings.last(
            start: parts
                .sublist(0, parts.length - 1)
                .join(joinStrings.separator),
            last: parts.last,
          );
  }

  static bool _isWorkWeek(List<int> days) =>
      days.length == AgendaLimits.workDays && days.last == DateTime.friday;

  /// «Nunca», «Miércoles y viernes», «De lunes a viernes», «Cada mes».
  static String repeat(AgendaRepeat repeat) {
    final AgendaTranslations$agenda$repeat$es repeatStrings = _strings.repeat;
    switch (repeat) {
      case NeverRepeats():
        return repeatStrings.never;
      case RepeatsDaily():
        return repeatStrings.daily;
      case RepeatsMonthly():
        return repeatStrings.monthly;
      case RepeatsYearly():
        return repeatStrings.yearly;
      case RepeatsWeekly(:final Set<int> weekdays):
        final List<int> days = weekdays.toList()..sort();
        if (days.length == DateTime.daysPerWeek) {
          return repeatStrings.daily;
        }
        return _isWorkWeek(days)
            ? repeatStrings.weekdays
            : _capitalized(_joined(days.map(weekday).toList()));
    }
  }

  /// Dentro de una frase: «cada día», «los miércoles y los viernes».
  static String repeatInSentence(AgendaRepeat repeat) {
    final AgendaTranslations$agenda$repeat$sentence$es sentenceStrings =
        _strings.repeat.sentence;
    switch (repeat) {
      case NeverRepeats():
        return sentenceStrings.never;
      case RepeatsDaily():
        return sentenceStrings.daily;
      case RepeatsMonthly():
        return sentenceStrings.monthly;
      case RepeatsYearly():
        return sentenceStrings.yearly;
      case RepeatsWeekly(:final Set<int> weekdays):
        final List<int> days = weekdays.toList()..sort();
        if (days.length == DateTime.daysPerWeek) {
          return sentenceStrings.daily;
        }
        return _isWorkWeek(days)
            ? sentenceStrings.weekdays
            : sentenceStrings.weekly(
                days: _joined(days.map(_everyWeekday).toList()),
              );
    }
  }

  /// Las opciones de «Avisar»: «Sin aviso», «1 h antes», «Ese día, a las
  /// 9:00» (de día entero).
  static String alert(AgendaAlert alert, {required bool isAllDay}) {
    final AgendaTranslations$agenda$alertScreen$es alertStrings =
        _strings.alertScreen;
    return switch (alert) {
      AgendaAlert.none => alertStrings.none,
      AgendaAlert.oneDay => alertStrings.dayBefore,
      _ when isAllDay => alertStrings.allDay(
        time: clock(AgendaItem.allDayAlertTime),
      ),
      AgendaAlert.atStart => alertStrings.atStart,
      _ => alertStrings.before(duration: duration(alert.before!)),
    };
  }

  /// «Recordatorio de las 20:00» o «Empieza en 1 h · de 15:00 a 16:00», para
  /// un aviso en el instante [now].
  static String alertMessage(
    AgendaOccurrence occurrence, {
    required DateTime now,
    required WallClock wallClock,
    bool isSilent = false,
  }) {
    final AgendaTranslations$agenda$alertView$es alertStrings =
        _strings.alertView;
    final AgendaItem item = occurrence.item;
    final AgendaTime? time = item.time;
    final String text;
    if (item.isReminder) {
      text = alertStrings.reminder(time: clock(time!));
    } else {
      final String dayText = dayInSentence(
        occurrence.day,
        CalendarDay.of(wallClock.toLocal(now)),
      );
      if (time == null) {
        text = _capitalized(alertStrings.allDayDay(day: dayText));
      } else {
        final Duration left = occurrence.startsAt.difference(now);
        final String start = switch (left) {
          _ when left <= Duration.zero => alertStrings.startsNow,
          _ when left > AgendaLimits.startsIn => alertStrings.startsDay(
            day: dayText,
          ),
          _ => alertStrings.startsIn(remaining: duration(left)),
        };
        final String range = alertStrings.range(
          start: short(time),
          end: short(item.endTime!),
        );
        text = '$start${_strings.list.separator}$range';
      }
    }
    return isSilent ? alertStrings.silent(text: text) : text;
  }

  /// El resumen de Ajustes: el de la cabecera y, sin nada pendiente, la hora
  /// de lo próximo («2 para hoy · próximo a las 15:00»).
  static String settingsSummary(AgendaBoard board, WallClock wallClock) {
    final String text = summary(board);
    if (board.unsnoozedPending.isNotEmpty) {
      return text;
    }
    for (final AgendaOccurrence occurrence in board.todayOccurrences) {
      if (!occurrence.item.isAllDay &&
          occurrence.startsAt.isAfter(board.minute)) {
        return _strings.summary.todayNext(
          today: text,
          at: at(localTime(occurrence.startsAt, wallClock)),
        );
      }
    }
    return text;
  }

  /// El resumen de la cabecera: «1 pendiente», «2 para hoy».
  static String summary(AgendaBoard board) {
    final AgendaTranslations$agenda$summary$es summaryStrings =
        _strings.summary;
    final int pending = board.unsnoozedPending.length;
    final int today = board.todayOccurrences.length;
    if (pending > 0) {
      return summaryStrings.pending(n: pending);
    }
    if (board.list.isEmpty) {
      return summaryStrings.empty;
    }
    return today > 0
        ? summaryStrings.today(n: today)
        : summaryStrings.nothingToday;
  }

  /// El detalle de una fila: «Hasta las 16:00 · avisa 1 h antes», «Cada año ·
  /// avisa a las 9:00», «Miércoles y viernes».
  static String rowDetail(AgendaItem item) {
    final AgendaTranslations$agenda$list$es listStrings = _strings.list;
    final AgendaTranslations$agenda$list$alert$es alertStrings =
        listStrings.alert;
    final AgendaTime? end = item.endTime;
    final String allDayTime = clock(AgendaItem.allDayAlertTime);
    final String? alertText = switch (item.alert) {
      _ when item.isReminder => null,
      AgendaAlert.none => null,
      AgendaAlert.oneDay when item.isAllDay => alertStrings.allDayBefore(
        time: allDayTime,
      ),
      AgendaAlert.oneDay => alertStrings.dayBefore,
      _ when item.isAllDay => alertStrings.allDay(time: allDayTime),
      AgendaAlert.atStart => alertStrings.atStart,
      final AgendaAlert alert => alertStrings.before(
        duration: duration(alert.before!),
      ),
    };
    final List<String> parts = <String>[
      if (end != null) listStrings.until(time: clock(end)),
      if (item.isRepeating) repeat(item.repeat),
      ?alertText,
    ];
    return parts.isEmpty
        ? listStrings.once
        : _capitalized(parts.join(listStrings.separator));
  }
}
