import 'package:agenda_domain/agenda_domain.dart';

import 'models/isar_agenda_entry.dart';

/// Conversión entre el dominio y el modelo Isar. Las fechas vuelven en UTC.
abstract final class AgendaMapper {
  static const String _never = 'never';
  static const String _daily = 'daily';
  static const String _weekly = 'weekly';
  static const String _monthly = 'monthly';
  static const String _yearly = 'yearly';

  static IsarAgendaEntry toIsar(AgendaEntry entry) {
    final AgendaItem item = entry.item;
    final AgendaRepeat repeat = item.repeat;
    return IsarAgendaEntry()
      ..id = item.id
      ..originId = item.originId
      ..revision = item.revision
      ..kind = item.kind.name
      ..name = item.name
      ..firstDay = item.firstDay
      ..timeMinutes = item.time?.minutesOfDay
      ..endTimeMinutes = item.endTime?.minutesOfDay
      ..repeat = switch (repeat) {
        NeverRepeats() => _never,
        RepeatsDaily() => _daily,
        RepeatsWeekly() => _weekly,
        RepeatsMonthly() => _monthly,
        RepeatsYearly() => _yearly,
      }
      ..repeatWeekdays = repeat is RepeatsWeekly
          ? (repeat.weekdays.toList()..sort())
          : <int>[]
      ..alert = item.alert.name
      ..soundsAtNight = item.soundsAtNight
      ..skippedDays = (item.skippedDays.toList()..sort())
      ..scheduledFrom = entry.scheduledFrom
      ..doneThrough = entry.doneThrough
      ..snoozedDay = entry.snoozedDay
      ..snoozedUntil = entry.snoozedUntil;
  }

  static AgendaEntry fromIsar(IsarAgendaEntry model) => AgendaEntry(
    item: _itemFromIsar(model),
    scheduledFrom: model.scheduledFrom.toUtc(),
    doneThrough: model.doneThrough?.toUtc(),
    snoozedDay: model.snoozedDay?.toUtc(),
    snoozedUntil: model.snoozedUntil?.toUtc(),
  );

  static AgendaItem _itemFromIsar(IsarAgendaEntry model) {
    final DateTime firstDay = model.firstDay.toUtc();
    final AgendaTime? time = _timeFromIsar(model.timeMinutes);
    final AgendaRepeat repeat = _repeatFromIsar(model);
    final Set<DateTime> skippedDays = model.skippedDays
        .map((DateTime day) => day.toUtc())
        .toSet();
    if (AgendaKind.values.byName(model.kind) == AgendaKind.reminder) {
      return AgendaItem.reminder(
        id: model.id,
        originId: model.originId,
        revision: model.revision,
        name: model.name,
        firstDay: firstDay,
        time: time!,
        repeat: repeat,
        soundsAtNight: model.soundsAtNight,
        skippedDays: skippedDays,
      );
    }
    final AgendaAlert alert = AgendaAlert.values.byName(model.alert);
    if (time == null) {
      return AgendaItem.allDay(
        id: model.id,
        originId: model.originId,
        revision: model.revision,
        name: model.name,
        firstDay: firstDay,
        repeat: repeat,
        alert: alert,
        soundsAtNight: model.soundsAtNight,
        skippedDays: skippedDays,
      );
    }
    return AgendaItem.event(
      id: model.id,
      originId: model.originId,
      revision: model.revision,
      name: model.name,
      firstDay: firstDay,
      time: time,
      endTime: _timeFromIsar(model.endTimeMinutes)!,
      repeat: repeat,
      alert: alert,
      soundsAtNight: model.soundsAtNight,
      skippedDays: skippedDays,
    );
  }

  static AgendaTime? _timeFromIsar(int? minutes) =>
      minutes == null ? null : AgendaTime.fromMinutes(minutes);

  static AgendaRepeat _repeatFromIsar(IsarAgendaEntry model) =>
      switch (model.repeat) {
        _never => const NeverRepeats(),
        _daily => const RepeatsDaily(),
        _weekly => RepeatsWeekly(model.repeatWeekdays.toSet()),
        _monthly => const RepeatsMonthly(),
        _yearly => const RepeatsYearly(),
        final String other => throw StateError(
          'Repetición desconocida: $other',
        ),
      };
}
