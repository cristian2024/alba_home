import 'package:wall_clock/wall_clock.dart';

import 'agenda_entry.dart';
import 'agenda_item.dart';
import 'agenda_occurrence.dart';

/// Cambiar o borrar algo de la agenda, entero o un solo día de la serie. Lo
/// que ya pasó no cambia.
///
/// Los que devuelven una lista dan todo lo que hay que guardar, a la vez.
abstract final class AgendaChanges {
  /// Cambia [entry] entero («Toda la serie») por [item], que tiene su mismo id.
  ///
  /// Si cambia el horario de una serie con un recordatorio pendiente, ese queda
  /// suelto, con el id [detachedId], para que no se pierda.
  static List<AgendaEntry> all(
    AgendaEntry entry,
    AgendaItem item, {
    required String detachedId,
    required DateTime now,
    required WallClock wallClock,
  }) {
    final AgendaItem before = entry.item;
    if (item.id != before.id) {
      throw ArgumentError.value(
        item.id,
        'item',
        'debe tener el id del que cambia',
      );
    }
    final bool keepsSchedule = item.hasSameScheduleAs(before);
    final AgendaItem changed = item.copyWith(
      originId: before.originId,
      revision: before.revision + 1,
      // También con otro horario: los días borrados no vuelven.
      skippedDays: before.skippedDays,
    );
    if (keepsSchedule) {
      return <AgendaEntry>[_withItem(entry, changed)];
    }
    final AgendaOccurrence? pending = before.isRepeating
        ? entry.pending(now, wallClock)
        : null;
    return <AgendaEntry>[
      AgendaEntry(item: changed, scheduledFrom: now.toUtc()),
      if (pending != null) _detached(entry, pending.day, id: detachedId),
    ];
  }

  /// Cambia solo la vez de [day] por [item], que tiene un id nuevo y no se
  /// repite.
  static List<AgendaEntry> onlyDay(
    AgendaEntry entry,
    DateTime day,
    AgendaItem item, {
    required DateTime now,
    required WallClock wallClock,
  }) {
    if (item.id == entry.item.id || item.isRepeating) {
      throw ArgumentError.value(
        item,
        'item',
        'debe tener un id nuevo y no repetirse',
      );
    }
    final AgendaEntry detached = _detached(entry, day, id: item.id);
    return <AgendaEntry>[
      withoutDay(entry, day, now: now, wallClock: wallClock),
      item.hasSameScheduleAs(detached.item)
          ? _withItem(detached, item)
          : AgendaEntry(item: item, scheduledFrom: now.toUtc()),
    ];
  }

  /// Borra solo la vez de [day].
  static AgendaEntry withoutDay(
    AgendaEntry entry,
    DateTime day, {
    required DateTime now,
    required WallClock wallClock,
  }) {
    final bool wasPending = entry.pending(now, wallClock)?.day == day;
    final bool wasSnoozed = entry.snoozedDay == day;
    return AgendaEntry(
      item: entry.item.copyWith(
        revision: entry.item.revision + 1,
        skippedDays: <DateTime>{...entry.item.skippedDays, day},
      ),
      scheduledFrom: entry.scheduledFrom,
      // Si era la pendiente, no reaparece una anterior a la que ya sustituyó.
      doneThrough: wasPending ? day : entry.doneThrough,
      snoozedDay: wasSnoozed ? null : entry.snoozedDay,
      snoozedUntil: wasSnoozed ? null : entry.snoozedUntil,
    );
  }

  /// La vez de [day] de una serie, suelta y como estaba.
  static AgendaEntry _detached(
    AgendaEntry entry,
    DateTime day, {
    required String id,
  }) => AgendaEntry(
    item: entry.item.onlyOn(day, id: id),
    scheduledFrom: entry.scheduledFrom,
    snoozedDay: entry.snoozedDay == day ? day : null,
    snoozedUntil: entry.snoozedDay == day ? entry.snoozedUntil : null,
  );

  static AgendaEntry _withItem(AgendaEntry entry, AgendaItem item) =>
      AgendaEntry(
        item: item,
        scheduledFrom: entry.scheduledFrom,
        doneThrough: entry.doneThrough,
        snoozedDay: entry.snoozedDay,
        snoozedUntil: entry.snoozedUntil,
      );
}
