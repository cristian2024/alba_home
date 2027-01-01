import 'package:agenda_domain/agenda_domain.dart';
import 'package:clock_contract/clock_contract.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:design_system/design_system.dart';
import 'package:wall_clock/wall_clock.dart';

import '../../domain/agenda_board.dart';
import '../../i18n/strings.g.dart';
import '../agenda_routes.dart';
import 'agenda_format.dart';
import 'agenda_limits.dart';

/// Prioridades de la agenda: menor número, más prioridad.
abstract final class AgendaPriorities {
  /// 4 · Un aviso de la agenda (09.2). El bloque de lo pendiente va con la
  /// misma, delante de los temporizadores en marcha.
  static const int alert = 4;

  /// Lo próximo de hoy: detrás de los temporizadores, el sonido y la próxima
  /// alarma.
  static const int upcoming = 13;
}

/// Ids del aviso, los bloques y las acciones.
abstract final class AgendaAmbientIds {
  static const String alert = 'agenda.alert';
  static const String pending = 'agenda.pending';
  static const String upcoming = 'agenda.upcoming';

  /// «Hecho» o «Entendido».
  static const String respond = 'respond';
}

/// Lo que la agenda publica para el reloj, como datos ya traducidos.
abstract final class AgendaAmbient {
  static const String sourceId = 'agenda';

  static AgendaTranslations$agenda$es get _strings => agendaStrings.agenda;

  /// El primer aviso abierto, con su propia pantalla. Los demás salen en ella
  /// al responderlo.
  static List<AmbientAlert> alerts(
    AgendaBoard board,
    WallClock wallClock,
    DateTime now,
  ) {
    final List<OpenAlert> open = board.visibleAlerts;
    if (open.isEmpty) {
      return const <AmbientAlert>[];
    }
    final OpenAlert alert = open.first;
    final AgendaItem item = alert.item;
    final AgendaTranslations$agenda$alertView$es alertStrings =
        _strings.alertView;
    return <AmbientAlert>[
      AmbientAlert(
        id: AgendaAmbientIds.alert,
        sourceId: sourceId,
        priority: AgendaPriorities.alert,
        presentation: AmbientAlertPresentation.fullScreen,
        icon:
            (item.isReminder ? AppIcons.bellRing : AppIcons.calendar).iconData,
        title: item.name,
        message: AgendaFormat.alertMessage(
          alert.occurrence,
          now: now,
          wallClock: wallClock,
          isSilent: alert.isSilent,
        ),
        actions: <AmbientAlertAction>[
          AmbientAlertAction(
            id: AgendaAmbientIds.respond,
            label: item.isReminder ? alertStrings.done : alertStrings.ok,
            isPrimary: true,
          ),
        ],
        route: AgendaRoutes.alert,
      ),
    ];
  }

  /// Dos bloques como mucho: lo pendiente, en ocre, y lo próximo de hoy (de
  /// noche, de esta noche).
  static List<AmbientStatus> statuses(AgendaBoard board, WallClock wallClock) {
    final (DateTime, DateTime)? night = _currentNight(board, wallClock);
    bool isVisible(DateTime at) =>
        night == null || (!at.isBefore(night.$1) && at.isBefore(night.$2));
    final List<AgendaOccurrence> pending = <AgendaOccurrence>[
      for (final AgendaOccurrence occurrence in board.unsnoozedPending)
        if (isVisible(occurrence.startsAt)) occurrence,
    ];
    return <AmbientStatus>[
      if (pending.isNotEmpty) _pendingBlock(pending),
      ?_upcomingBlock(
        board,
        wallClock,
        isNight: night != null,
        isVisible: isVisible,
      ),
    ];
  }

  static AmbientStatus _pendingBlock(List<AgendaOccurrence> pending) {
    final AgendaTranslations$agenda$block$es blockStrings = _strings.block;
    final bool single = pending.length == 1;
    final AgendaItem item = pending.first.item;
    final AgendaTime time = item.time!;
    return AmbientStatus(
      id: AgendaAmbientIds.pending,
      sourceId: sourceId,
      icon: AppIcons.bell.iconData,
      label: single ? AgendaFormat.short(time) : '${pending.length}',
      detail: single ? item.name : blockStrings.pending,
      semanticLabel: single
          ? blockStrings.pendingSemantic(
              at: AgendaFormat.at(time),
              name: item.name,
            )
          : blockStrings.manySemantic(n: pending.length),
      priority: AgendaPriorities.alert,
      urgency: AmbientUrgency.warning,
      route: AgendaRoutes.base,
    );
  }

  static AmbientStatus? _upcomingBlock(
    AgendaBoard board,
    WallClock wallClock, {
    required bool isNight,
    required bool Function(DateTime at) isVisible,
  }) {
    final AgendaTranslations$agenda$block$es blockStrings = _strings.block;
    final DateTime tomorrow = wallClock.localToUtc(
      board.today.year,
      board.today.month,
      board.today.day + 1,
      0,
      0,
    );

    // De noche, también lo de después de medianoche.
    bool isSoon(DateTime at) =>
        at.isAfter(board.minute) &&
        (isNight ? isVisible(at) : at.isBefore(tomorrow));
    (DateTime, AgendaItem)? first;
    void consider(DateTime at, AgendaItem item) {
      final (DateTime, AgendaItem)? current = first;
      if (isSoon(at) && (current == null || at.isBefore(current.$1))) {
        first = (at, item);
      }
    }

    for (final AgendaOccurrence occurrence in board.list.pending) {
      final DateTime? until = board.snoozedUntil(occurrence);
      if (until != null) {
        consider(until, occurrence.item);
      }
    }
    for (final AgendaDay day in board.list.days.take(AgendaLimits.clockDays)) {
      for (final AgendaOccurrence occurrence in day.occurrences) {
        if (!occurrence.item.isAllDay) {
          consider(occurrence.startsAt, occurrence.item);
        }
      }
    }
    final (DateTime, AgendaItem)? next = first;
    if (next != null) {
      final AgendaTime time = AgendaFormat.localTime(next.$1, wallClock);
      return _block(
        next.$2,
        AgendaFormat.short(time),
        blockStrings.semantic(at: AgendaFormat.at(time), name: next.$2.name),
      );
    }
    if (isNight) {
      return null;
    }
    for (final AgendaOccurrence occurrence in board.todayOccurrences) {
      final AgendaItem item = occurrence.item;
      if (item.isAllDay) {
        return _block(
          item,
          blockStrings.allDay,
          blockStrings.allDaySemantic(name: item.name),
        );
      }
    }
    return null;
  }

  static AmbientStatus _block(
    AgendaItem item,
    String label,
    String semanticLabel,
  ) => AmbientStatus(
    id: AgendaAmbientIds.upcoming,
    sourceId: sourceId,
    icon: (item.isReminder ? AppIcons.bell : AppIcons.calendar).iconData,
    label: label,
    detail: item.name,
    semanticLabel: semanticLabel,
    priority: AgendaPriorities.upcoming,
    route: AgendaRoutes.base,
  );

  /// Cuándo empezó y cuándo acaba la noche en curso; `null` si es de día.
  static (DateTime, DateTime)? _currentNight(
    AgendaBoard board,
    WallClock wallClock,
  ) {
    final NightHours? hours = board.nightHours;
    final AgendaTime time = AgendaFormat.localTime(board.minute, wallClock);
    final int now = time.minutesOfDay;
    if (hours == null || !hours.includes(now)) {
      return null;
    }
    DateTime instant(int dayOffset, int minutes) => wallClock.localToUtc(
      board.today.year,
      board.today.month,
      board.today.day + dayOffset,
      minutes ~/ Duration.minutesPerHour,
      minutes % Duration.minutesPerHour,
    );
    return (
      instant(hours.start > now ? -1 : 0, hours.start),
      instant(hours.end <= now ? 1 : 0, hours.end),
    );
  }
}
