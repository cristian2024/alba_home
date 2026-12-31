import 'package:equatable/equatable.dart';
import 'package:wall_clock/wall_clock.dart';

import 'agenda_item.dart';
import 'agenda_time.dart';

/// Una vez concreta de un recordatorio o un evento, con sus instantes en UTC.
class AgendaOccurrence extends Equatable {
  /// La de [item] en [day], un día en el que toca.
  factory AgendaOccurrence.on(
    DateTime day,
    AgendaItem item,
    WallClock wallClock,
  ) {
    final AgendaTime? time = item.time;
    final AgendaTime? endTime = item.endTime;
    DateTime instant(int dayOffset, int minutes) => wallClock.localToUtc(
      day.year,
      day.month,
      day.day + dayOffset,
      minutes ~/ Duration.minutesPerHour,
      minutes % Duration.minutesPerHour,
    );

    final AgendaTime startAlertTime = time ?? AgendaItem.allDayAlertTime;
    final DateTime startAlertAt = instant(0, startAlertTime.minutesOfDay);
    final DateTime startsAt = instant(0, time?.minutesOfDay ?? 0);
    final DateTime endsAt = switch ((time, endTime)) {
      (null, _) => instant(1, 0),
      (final AgendaTime start, final AgendaTime end) => instant(
        end.compareTo(start) < 0 ? 1 : 0,
        end.minutesOfDay,
      ),
      (_, null) => startsAt,
    };
    final DateTime? alertAt = switch (item.alert) {
      AgendaAlert.none => null,
      // Por el calendario, no restando 24 h: con cambio de hora no es lo mismo.
      AgendaAlert.oneDay => instant(-1, startAlertTime.minutesOfDay),
      _ when time == null => startAlertAt,
      final AgendaAlert alert => startsAt.subtract(alert.before!),
    };
    return AgendaOccurrence._(
      item: item,
      day: day,
      startsAt: startsAt,
      endsAt: endsAt,
      alertAt: alertAt,
      startAlertAt: startAlertAt,
    );
  }

  const AgendaOccurrence._({
    required this.item,
    required this.day,
    required this.startsAt,
    required this.endsAt,
    required this.alertAt,
    required this.startAlertAt,
  });

  final AgendaItem item;

  /// El día en que empieza (día de calendario).
  final DateTime day;

  /// Cuándo empieza; en los de día entero, la medianoche local.
  final DateTime startsAt;

  /// Cuándo acaba; en un recordatorio, lo mismo que [startsAt].
  final DateTime endsAt;

  /// Cuándo avisa; `null` si no avisa.
  final DateTime? alertAt;

  /// Cuándo avisa «al empezar»: a su hora, o a las 9:00 si es de día entero.
  final DateTime startAlertAt;

  @override
  List<Object?> get props => <Object?>[
    item,
    day,
    startsAt,
    endsAt,
    alertAt,
    startAlertAt,
  ];
}
