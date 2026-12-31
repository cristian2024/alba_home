import 'package:core_utils/core_utils.dart';
import 'package:equatable/equatable.dart';

import 'agenda_repeat.dart';
import 'agenda_time.dart';

enum AgendaKind {
  /// Algo que hay que hacer, a una hora. Queda pendiente hasta marcarlo.
  reminder,

  /// Algo que ocurre, con principio y fin o de día entero. Pasa solo.
  event,
}

/// Cuándo avisa un evento. Un recordatorio avisa siempre a su hora.
enum AgendaAlert {
  none(null),
  atStart(Duration.zero),
  tenMinutes(Duration(minutes: 10)),
  thirtyMinutes(Duration(minutes: 30)),
  oneHour(Duration(hours: 1)),

  /// El día anterior a la misma hora.
  oneDay(Duration(days: 1));

  const AgendaAlert(this.before);

  /// Con cuánta antelación; `null` si no avisa.
  final Duration? before;
}

/// Un recordatorio o un evento, con todo lo que elige el usuario. Lo que pasa
/// con él (hecho, pospuesto) va en `AgendaEntry`.
class AgendaItem extends Equatable {
  /// Un recordatorio a las [time] del día [firstDay].
  AgendaItem.reminder({
    required this.id,
    required this.name,
    required this.firstDay,
    required AgendaTime this.time,
    this.repeat = const NeverRepeats(),
    this.soundsAtNight = false,
    this.revision = 1,
    Set<DateTime> skippedDays = const <DateTime>{},
    String? originId,
  }) : kind = AgendaKind.reminder,
       endTime = null,
       alert = AgendaAlert.atStart,
       originId = originId ?? id,
       skippedDays = Set<DateTime>.unmodifiable(skippedDays) {
    _check();
  }

  /// Un evento de [time] a [endTime]. Si [endTime] es anterior, acaba al día
  /// siguiente.
  AgendaItem.event({
    required this.id,
    required this.name,
    required this.firstDay,
    required AgendaTime this.time,
    required AgendaTime this.endTime,
    this.repeat = const NeverRepeats(),
    this.alert = AgendaAlert.oneHour,
    this.soundsAtNight = false,
    this.revision = 1,
    Set<DateTime> skippedDays = const <DateTime>{},
    String? originId,
  }) : kind = AgendaKind.event,
       originId = originId ?? id,
       skippedDays = Set<DateTime>.unmodifiable(skippedDays) {
    _check();
  }

  /// Un evento de día entero. Avisa a las [allDayAlertTime] de ese día, o del
  /// anterior con [AgendaAlert.oneDay].
  AgendaItem.allDay({
    required this.id,
    required this.name,
    required this.firstDay,
    this.repeat = const NeverRepeats(),
    this.alert = AgendaAlert.atStart,
    this.soundsAtNight = false,
    this.revision = 1,
    Set<DateTime> skippedDays = const <DateTime>{},
    String? originId,
  }) : kind = AgendaKind.event,
       time = null,
       endTime = null,
       originId = originId ?? id,
       skippedDays = Set<DateTime>.unmodifiable(skippedDays) {
    _check();
  }

  /// Caracteres que admite el nombre.
  static const int maxNameLength = 80;

  /// A qué hora avisan los eventos de día entero.
  static final AgendaTime allDayAlertTime = AgendaTime(9, 0);

  /// UUID v4.
  final String id;

  /// El id con el que nació, en la app en la que se creó. Lo conservan sus
  /// copias, para reconocerlas.
  final String originId;

  /// Sube con cada cambio: entre dos copias, la mayor es la más nueva.
  final int revision;

  final AgendaKind kind;
  final String name;

  /// Primer día (día de calendario, `CalendarDay`). Con ciertos días de la
  /// semana, la primera vez es el primero de ellos desde este.
  final DateTime firstDay;

  /// Hora a la que empieza o avisa; `null` en los de día entero.
  final AgendaTime? time;

  /// Hora a la que acaba un evento; `null` en los demás.
  final AgendaTime? endTime;

  final AgendaRepeat repeat;
  final AgendaAlert alert;

  /// Si suena también dentro del horario de noche.
  final bool soundsAtNight;

  /// Días de la serie que se borraron o se cambiaron por separado.
  final Set<DateTime> skippedDays;

  bool get isReminder => kind == AgendaKind.reminder;
  bool get isAllDay => time == null;
  bool get isRepeating => repeat is! NeverRepeats;

  /// Si [other] ocurre y avisa a la vez que este (puede cambiar el nombre).
  bool hasSameScheduleAs(AgendaItem other) =>
      kind == other.kind &&
      firstDay == other.firstDay &&
      time == other.time &&
      endTime == other.endTime &&
      repeat == other.repeat &&
      alert == other.alert;

  /// Copia con otra identidad, otros días saltados u otra versión. Lo que
  /// elige el usuario se cambia creando otro con el mismo id.
  AgendaItem copyWith({
    String? id,
    String? originId,
    int? revision,
    Set<DateTime>? skippedDays,
  }) => AgendaItem._(
    id: id ?? this.id,
    originId: originId ?? this.originId,
    revision: revision ?? this.revision,
    skippedDays: Set<DateTime>.unmodifiable(skippedDays ?? this.skippedDays),
    kind: kind,
    name: name,
    firstDay: firstDay,
    time: time,
    endTime: endTime,
    repeat: repeat,
    alert: alert,
    soundsAtNight: soundsAtNight,
  );

  /// Este mismo, una sola vez, en [day] y con el id [id].
  AgendaItem onlyOn(DateTime day, {required String id}) => AgendaItem._(
    id: id,
    originId: id,
    revision: 1,
    skippedDays: const <DateTime>{},
    kind: kind,
    name: name,
    firstDay: day,
    time: time,
    endTime: endTime,
    repeat: const NeverRepeats(),
    alert: alert,
    soundsAtNight: soundsAtNight,
  );

  AgendaItem._({
    required this.id,
    required this.originId,
    required this.revision,
    required this.skippedDays,
    required this.kind,
    required this.name,
    required this.firstDay,
    required this.time,
    required this.endTime,
    required this.repeat,
    required this.alert,
    required this.soundsAtNight,
  }) {
    _check();
  }

  void _check() {
    if (name.trim().isEmpty || name.length > maxNameLength) {
      throw ArgumentError.value(
        name,
        'name',
        'necesita entre 1 y $maxNameLength caracteres',
      );
    }
    if (revision < 1) {
      throw ArgumentError.value(revision, 'revision', 'empieza en 1');
    }
    for (final DateTime day in <DateTime>[firstDay, ...skippedDays]) {
      if (!day.isUtc || day != CalendarDay.of(day)) {
        throw ArgumentError.value(
          day,
          'day',
          'debe ser un día de calendario (medianoche UTC)',
        );
      }
    }
  }

  @override
  List<Object?> get props => <Object?>[
    id,
    originId,
    revision,
    kind,
    name,
    firstDay,
    time,
    endTime,
    repeat,
    alert,
    soundsAtNight,
    skippedDays,
  ];

  @override
  bool get stringify => true;
}
