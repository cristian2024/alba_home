import 'package:storage_isar/adapter.dart';

part 'isar_agenda_entry.g.dart';

/// Un recordatorio o un evento en Isar, con lo que ha pasado con él. Los
/// enumerados van por su nombre.
@collection
class IsarAgendaEntry {
  Id isarId = Isar.autoIncrement;

  @Index(unique: true, replace: true)
  late String id; // UUID v4

  late String originId;
  late int revision;
  late String kind;
  late String name;

  /// Día de calendario (medianoche UTC).
  late DateTime firstDay;

  /// Minutos desde medianoche. `null` en los eventos de día entero.
  int? timeMinutes;

  /// Minutos desde medianoche. Solo en los eventos con horas.
  int? endTimeMinutes;

  /// `never`, `daily`, `weekly`, `monthly` o `yearly`.
  late String repeat;

  /// Solo con `weekly`: de 1 (lunes) a 7 (domingo).
  List<int> repeatWeekdays = <int>[];

  late String alert;
  late bool soundsAtNight;

  /// Días de calendario.
  List<DateTime> skippedDays = <DateTime>[];

  late DateTime scheduledFrom;

  /// Día de calendario.
  DateTime? doneThrough;

  /// Día de calendario.
  DateTime? snoozedDay;
  DateTime? snoozedUntil;
}
