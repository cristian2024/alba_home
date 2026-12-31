import 'package:core_utils/core_utils.dart';
import 'package:equatable/equatable.dart';
import 'package:wall_clock/wall_clock.dart';

import 'agenda_entry.dart';
import 'agenda_occurrence.dart';

/// Lo que toca un día de la lista.
class AgendaDay extends Equatable {
  const AgendaDay({required this.day, required this.occurrences});

  /// Día de calendario.
  final DateTime day;

  /// Primero lo de día entero y después por hora.
  final List<AgendaOccurrence> occurrences;

  @override
  List<Object?> get props => <Object?>[day, occurrences];
}

/// La agenda ordenada: lo pendiente, y lo próximo por días. De cada serie sale
/// solo la próxima vez.
class AgendaList extends Equatable {
  const AgendaList({required this.pending, required this.days});

  factory AgendaList.of(
    Iterable<AgendaEntry> entries, {
    required DateTime now,
    required WallClock wallClock,
  }) {
    final DateTime today = CalendarDay.of(wallClock.toLocal(now));
    final List<AgendaOccurrence> pending = <AgendaOccurrence>[];
    final Map<DateTime, List<AgendaOccurrence>> byDay =
        <DateTime, List<AgendaOccurrence>>{};
    for (final AgendaEntry entry in entries) {
      final AgendaOccurrence? late = entry.pending(now, wallClock);
      if (late != null) {
        pending.add(late);
      }
      final AgendaOccurrence? next = entry.next(now, wallClock);
      if (next != null) {
        // Uno que empezó ayer y aún no acaba sale en lo de hoy.
        final DateTime day = next.day.isBefore(today) ? today : next.day;
        byDay.putIfAbsent(day, () => <AgendaOccurrence>[]).add(next);
      }
    }
    final List<DateTime> days = byDay.keys.toList()..sort();
    return AgendaList(
      pending: pending..sort(_compare),
      days: <AgendaDay>[
        for (final DateTime day in days)
          AgendaDay(day: day, occurrences: byDay[day]!..sort(_compare)),
      ],
    );
  }

  /// Recordatorios que ya avisaron y no se han hecho, del más antiguo al más
  /// nuevo.
  final List<AgendaOccurrence> pending;

  final List<AgendaDay> days;

  bool get isEmpty => pending.isEmpty && days.isEmpty;

  static int _compare(AgendaOccurrence a, AgendaOccurrence b) {
    final int byStart = a.startsAt.compareTo(b.startsAt);
    if (byStart != 0) {
      return byStart;
    }
    if (a.item.isAllDay != b.item.isAllDay) {
      return a.item.isAllDay ? -1 : 1;
    }
    final int byName = a.item.name.compareTo(b.item.name);
    return byName != 0 ? byName : a.item.id.compareTo(b.item.id);
  }

  @override
  List<Object?> get props => <Object?>[pending, days];
}
