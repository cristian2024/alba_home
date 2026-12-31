import 'package:core_utils/core_utils.dart';
import 'package:equatable/equatable.dart';
import 'package:wall_clock/wall_clock.dart';

import 'agenda_item.dart';
import 'agenda_occurrence.dart';
import 'agenda_time.dart';

/// Cuánto se pospone un recordatorio.
enum AgendaSnooze {
  tenMinutes,
  oneHour,

  /// Mañana, a la hora del recordatorio.
  tomorrow;

  static const Duration _short = Duration(minutes: 10);
  static const Duration _long = Duration(hours: 1);

  /// Hasta cuándo, si se pospone [item] en [now].
  DateTime until(AgendaItem item, DateTime now, WallClock wallClock) {
    switch (this) {
      case AgendaSnooze.tenMinutes:
        return now.toUtc().add(_short);
      case AgendaSnooze.oneHour:
        return now.toUtc().add(_long);
      case AgendaSnooze.tomorrow:
        final DateTime today = wallClock.toLocal(now);
        final AgendaTime time = item.time ?? AgendaItem.allDayAlertTime;
        return wallClock.localToUtc(
          today.year,
          today.month,
          today.day + 1,
          time.hour,
          time.minute,
        );
    }
  }
}

/// Un aviso que toca dar.
class AgendaRing extends Equatable {
  const AgendaRing({
    required this.at,
    required this.occurrence,
    this.isRepeated = false,
  });

  /// Cuándo, en UTC.
  final DateTime at;

  final AgendaOccurrence occurrence;

  /// Si es la segunda vez, porque a la primera nadie respondió.
  final bool isRepeated;

  @override
  List<Object?> get props => <Object?>[at, occurrence, isRepeated];
}

/// Un recordatorio o un evento con lo que ha pasado con él: hasta qué día está
/// hecho y si hay una vez pospuesta.
class AgendaEntry extends Equatable {
  /// Lanza [ArgumentError] si algún instante no está en UTC o si solo se da
  /// uno de [snoozedDay] y [snoozedUntil].
  AgendaEntry({
    required this.item,
    required this.scheduledFrom,
    this.doneThrough,
    this.snoozedDay,
    this.snoozedUntil,
  }) {
    for (final DateTime? instant in <DateTime?>[
      scheduledFrom,
      doneThrough,
      snoozedDay,
      snoozedUntil,
    ]) {
      if (instant != null && !instant.isUtc) {
        throw ArgumentError.value(instant, 'instant', 'debe estar en UTC');
      }
    }
    if ((snoozedDay == null) != (snoozedUntil == null)) {
      throw ArgumentError('snoozedDay y snoozedUntil van juntos');
    }
  }

  /// Lo que se espera antes de volver a avisar de un recordatorio sin
  /// respuesta.
  static const Duration repeatAfter = Duration(minutes: 10);

  final AgendaItem item;

  /// Desde cuándo vale su horario, en UTC. Lo que tocaría antes no cuenta: al
  /// crear o mover algo a una hora que ya pasó no nace pendiente.
  final DateTime scheduledFrom;

  /// Hasta qué día (incluido) está hecho; `null` si ninguno.
  final DateTime? doneThrough;

  /// El día cuya vez se pospuso, y hasta cuándo. En un evento, «Recordar al
  /// empezar».
  final DateTime? snoozedDay;
  final DateTime? snoozedUntil;

  /// El recordatorio que ya avisó y no se ha hecho; `null` si no hay. En una
  /// serie solo cuenta el último: sustituye a los anteriores.
  AgendaOccurrence? pending(DateTime now, WallClock wallClock) {
    if (!item.isReminder) {
      return null;
    }
    DateTime? day = item.repeat.onOrBefore(
      CalendarDay.of(wallClock.toLocal(now)),
      firstDay: item.firstDay,
    );
    while (day != null && !_isDone(day)) {
      final AgendaOccurrence occurrence = AgendaOccurrence.on(
        day,
        item,
        wallClock,
      );
      if (occurrence.startsAt.isBefore(scheduledFrom)) {
        return null;
      }
      if (!occurrence.startsAt.isAfter(now) &&
          !item.skippedDays.contains(day)) {
        return occurrence;
      }
      day = item.repeat.onOrBefore(_dayAfter(day, -1), firstDay: item.firstDay);
    }
    return null;
  }

  /// Hasta cuándo está pospuesto lo pendiente; `null` si no lo está.
  DateTime? pendingSnoozedUntil(DateTime now, WallClock wallClock) {
    final DateTime? until = snoozedUntil;
    final bool isSnoozed =
        until != null &&
        until.isAfter(now) &&
        pending(now, wallClock)?.day == snoozedDay;
    return isSnoozed ? until : null;
  }

  /// La próxima vez: la primera que no ha llegado o, en un evento, que no ha
  /// acabado. `null` si no queda ninguna.
  AgendaOccurrence? next(DateTime now, WallClock wallClock) => _firstFrom(
    // Un evento de ayer puede acabar hoy.
    _dayAfter(CalendarDay.of(wallClock.toLocal(now)), -1),
    wallClock,
    (AgendaOccurrence occurrence) => occurrence.endsAt.isAfter(now),
  );

  /// El próximo aviso después de [now]; `null` si no queda ninguno.
  AgendaRing? nextRing(DateTime now, WallClock wallClock) {
    final List<AgendaRing> rings = <AgendaRing>[
      ?_scheduledRing(now, wallClock),
      ?_openRing(now, wallClock),
    ]..removeWhere((AgendaRing ring) => !ring.at.isAfter(now));
    if (rings.isEmpty) {
      return null;
    }
    return rings.reduce(
      (AgendaRing a, AgendaRing b) => b.at.isBefore(a.at) ? b : a,
    );
  }

  /// El aviso de la próxima vez que no ha avisado.
  AgendaRing? _scheduledRing(DateTime now, WallClock wallClock) {
    if (item.alert == AgendaAlert.none) {
      return null;
    }
    final AgendaOccurrence? occurrence = _firstFrom(
      CalendarDay.of(wallClock.toLocal(now)),
      wallClock,
      (AgendaOccurrence occurrence) => occurrence.alertAt!.isAfter(now),
    );
    return occurrence == null
        ? null
        : AgendaRing(at: occurrence.alertAt!, occurrence: occurrence);
  }

  /// El de una vez que ya avisó: pospuesta, o la repetición de un recordatorio
  /// sin respuesta.
  AgendaRing? _openRing(DateTime now, WallClock wallClock) {
    final DateTime? day = snoozedDay;
    final DateTime? until = snoozedUntil;
    if (!item.isReminder) {
      return day == null || item.skippedDays.contains(day)
          ? null
          : AgendaRing(
              at: until!,
              occurrence: AgendaOccurrence.on(day, item, wallClock),
            );
    }
    final AgendaOccurrence? occurrence = pending(now, wallClock);
    if (occurrence == null) {
      return null;
    }
    final bool isSnoozed = occurrence.day == day;
    final DateTime firstAt = isSnoozed ? until! : occurrence.startsAt;
    return isSnoozed && firstAt.isAfter(now)
        ? AgendaRing(at: firstAt, occurrence: occurrence)
        : AgendaRing(
            at: firstAt.add(repeatAfter),
            occurrence: occurrence,
            isRepeated: true,
          );
  }

  AgendaOccurrence? _firstFrom(
    DateTime from,
    WallClock wallClock,
    bool Function(AgendaOccurrence) accepts,
  ) {
    DateTime? day = item.repeat.onOrAfter(from, firstDay: item.firstDay);
    while (day != null) {
      if (!item.skippedDays.contains(day) && !_isDone(day)) {
        final AgendaOccurrence occurrence = AgendaOccurrence.on(
          day,
          item,
          wallClock,
        );
        if (accepts(occurrence)) {
          return occurrence;
        }
      }
      day = item.repeat.onOrAfter(_dayAfter(day, 1), firstDay: item.firstDay);
    }
    return null;
  }

  bool _isDone(DateTime day) =>
      doneThrough != null && !day.isAfter(doneThrough!);

  /// Si ya no queda nada: ni pendiente, ni próximas veces, ni avisos. Se puede
  /// borrar.
  bool isOver(DateTime now, WallClock wallClock) =>
      pending(now, wallClock) == null &&
      next(now, wallClock) == null &&
      nextRing(now, wallClock) == null;

  /// «Hecho» en la vez de [day], también antes de su hora. Lo anterior queda
  /// hecho. Para deshacerlo se guarda de nuevo el de antes.
  AgendaEntry done(DateTime day) => AgendaEntry(
    item: item,
    scheduledFrom: scheduledFrom,
    doneThrough: _isDone(day) ? doneThrough : day,
  );

  /// Pospone la vez de [day] hasta [until]. No mueve la serie.
  AgendaEntry snoozed(DateTime day, {required DateTime until}) => AgendaEntry(
    item: item,
    scheduledFrom: scheduledFrom,
    doneThrough: doneThrough,
    snoozedDay: day,
    snoozedUntil: until,
  );

  @override
  List<Object?> get props => <Object?>[
    item,
    scheduledFrom,
    doneThrough,
    snoozedDay,
    snoozedUntil,
  ];

  @override
  bool get stringify => true;
}

DateTime _dayAfter(DateTime day, int days) =>
    DateTime.utc(day.year, day.month, day.day + days);
