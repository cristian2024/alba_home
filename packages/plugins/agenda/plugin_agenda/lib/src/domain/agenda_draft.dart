import 'package:agenda_domain/agenda_domain.dart';
import 'package:core_utils/core_utils.dart';
import 'package:equatable/equatable.dart';

/// Lo que se está creando o editando.
class AgendaDraft extends Equatable {
  const AgendaDraft({
    required this.kind,
    required this.name,
    required this.day,
    required this.time,
    required this.endTime,
    this.isAllDay = false,
    this.repeat = const NeverRepeats(),
    this.alert = AgendaAlert.oneHour,
    this.soundsAtNight = false,
  });

  /// Uno nuevo a la próxima hora en punto de [localNow]. Un evento dura una
  /// hora.
  factory AgendaDraft.fresh(DateTime localNow) {
    final DateTime start = DateTime.utc(
      localNow.year,
      localNow.month,
      localNow.day,
      localNow.hour + 1,
    );
    return AgendaDraft(
      kind: AgendaKind.reminder,
      name: '',
      day: CalendarDay.of(start),
      time: AgendaTime(start.hour, 0),
      endTime: AgendaTime((start.hour + 1) % Duration.hoursPerDay, 0),
    );
  }

  /// Para editar la vez de [day] de [item].
  factory AgendaDraft.of(AgendaItem item, DateTime day) {
    final AgendaTime time = item.time ?? AgendaItem.allDayAlertTime;
    return AgendaDraft(
      kind: item.kind,
      name: item.name,
      day: day,
      time: time,
      endTime:
          item.endTime ??
          AgendaTime((time.hour + 1) % Duration.hoursPerDay, time.minute),
      isAllDay: item.isAllDay,
      repeat: item.repeat,
      alert: item.alert,
      soundsAtNight: item.soundsAtNight,
    );
  }

  final AgendaKind kind;

  /// Vacío hasta que se escribe.
  final String name;

  /// Día de calendario.
  final DateTime day;
  final AgendaTime time;

  /// Solo en los eventos con hora.
  final AgendaTime endTime;

  /// Solo en los eventos.
  final bool isAllDay;
  final AgendaRepeat repeat;

  /// Solo en los eventos.
  final AgendaAlert alert;
  final bool soundsAtNight;

  bool get isReminder => kind == AgendaKind.reminder;

  /// Lo que dura el evento; si [endTime] es anterior, acaba al día siguiente.
  Duration get length {
    final int minutes = endTime.minutesOfDay - time.minutesOfDay;
    return Duration(
      minutes: minutes < 0 ? minutes + Duration.minutesPerDay : minutes,
    );
  }

  /// Si ocurre el mismo día y a las mismas horas que [other].
  bool hasSameMomentAs(AgendaDraft other) =>
      kind == other.kind &&
      day == other.day &&
      time == other.time &&
      isAllDay == other.isAllDay &&
      (isReminder || isAllDay || endTime == other.endTime);

  /// Como elemento con el id [id]. Un nombre vacío no vale para guardar;
  /// [placeholderName] sirve para calcular cuándo avisará mientras tanto.
  AgendaItem toItem(
    String id, {
    DateTime? firstDay,
    AgendaRepeat? repeat,
    String placeholderName = '',
  }) {
    final String itemName = name.trim().isEmpty ? placeholderName : name.trim();
    final DateTime first = firstDay ?? day;
    final AgendaRepeat itemRepeat = repeat ?? this.repeat;
    if (isReminder) {
      return AgendaItem.reminder(
        id: id,
        name: itemName,
        firstDay: first,
        time: time,
        repeat: itemRepeat,
        soundsAtNight: soundsAtNight,
      );
    }
    if (isAllDay) {
      return AgendaItem.allDay(
        id: id,
        name: itemName,
        firstDay: first,
        repeat: itemRepeat,
        alert: alert,
        soundsAtNight: soundsAtNight,
      );
    }
    return AgendaItem.event(
      id: id,
      name: itemName,
      firstDay: first,
      time: time,
      endTime: endTime,
      repeat: itemRepeat,
      alert: alert,
      soundsAtNight: soundsAtNight,
    );
  }

  AgendaDraft copyWith({
    AgendaKind? kind,
    String? name,
    DateTime? day,
    AgendaTime? time,
    AgendaTime? endTime,
    bool? isAllDay,
    AgendaRepeat? repeat,
    AgendaAlert? alert,
    bool? soundsAtNight,
  }) => AgendaDraft(
    kind: kind ?? this.kind,
    name: name ?? this.name,
    day: day ?? this.day,
    time: time ?? this.time,
    endTime: endTime ?? this.endTime,
    isAllDay: isAllDay ?? this.isAllDay,
    repeat: repeat ?? this.repeat,
    alert: alert ?? this.alert,
    soundsAtNight: soundsAtNight ?? this.soundsAtNight,
  );

  /// Con otra hora de empezar: el final se mueve con ella.
  AgendaDraft startingAt(AgendaTime start) => copyWith(
    time: start,
    endTime: AgendaTime.fromMinutes(
      (start.minutesOfDay + length.inMinutes) % Duration.minutesPerDay,
    ),
  );

  /// De día entero o con horas. Los avisos de unos minutos antes solo valen
  /// con horas.
  AgendaDraft withAllDay(bool allDay) => copyWith(
    isAllDay: allDay,
    alert: switch (alert) {
      AgendaAlert.none || AgendaAlert.oneDay => alert,
      _ => allDay ? AgendaAlert.atStart : AgendaAlert.oneHour,
    },
  );

  /// En otro día o con otra repetición. Con ciertos días de la semana, pasa al
  /// primero de ellos.
  AgendaDraft on(DateTime day, AgendaRepeat repeat) => copyWith(
    day: repeat is RepeatsWeekly ? repeat.onOrAfter(day, firstDay: day) : day,
    repeat: repeat,
  );

  @override
  List<Object?> get props => <Object?>[
    kind,
    name,
    day,
    time,
    endTime,
    isAllDay,
    repeat,
    alert,
    soundsAtNight,
  ];
}
