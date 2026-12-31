import 'dart:async';

import 'package:agenda_domain/agenda_domain.dart';
import 'package:bloc/bloc.dart';
import 'package:clock_contract/clock_contract.dart';
import 'package:equatable/equatable.dart';

import '../../agenda_dependencies.dart';
import '../../domain/agenda_board.dart';
import '../../domain/agenda_draft.dart';
import '../common/agenda_format.dart';

/// Cuándo avisará lo que se edita.
sealed class AgendaForecast extends Equatable {
  const AgendaForecast();

  @override
  List<Object?> get props => const <Object?>[];
}

/// Ya pasó: guardarlo no serviría de nada.
class ForecastPast extends AgendaForecast {
  const ForecastPast();
}

/// Un evento sin aviso.
class ForecastNoAlert extends AgendaForecast {
  const ForecastNoAlert();
}

/// Aún no ha pasado, pero la hora de avisar sí.
class ForecastAlertPast extends AgendaForecast {
  const ForecastAlertPast();
}

/// Avisará a las [at] (UTC), sin sonido si [isSilent].
class ForecastRings extends AgendaForecast {
  const ForecastRings(this.at, {required this.isSilent});

  final DateTime at;
  final bool isSilent;

  @override
  List<Object?> get props => <Object?>[at, isSilent];
}

/// Estado de crear o editar (10.3 a 10.3d).
class AgendaEditState extends Equatable {
  const AgendaEditState({
    required this.draft,
    required this.original,
    required this.minute,
    required this.today,
    required this.forecast,
    this.entry,
    this.day,
    this.nightHours,
    this.alertsAtNight = false,
    this.isMissing = false,
  });

  final AgendaDraft draft;

  /// Cómo estaba al abrir.
  final AgendaDraft original;

  /// El minuto en curso, en UTC, y el día de hoy.
  final DateTime minute;
  final DateTime today;
  final AgendaForecast forecast;

  /// Lo que se edita y la vez desde la que se abrió; `null` si es nuevo.
  final AgendaEntry? entry;
  final DateTime? day;
  final NightHours? nightHours;

  /// Si avisa dentro del horario de noche: aparece «Sonar también de noche».
  final bool alertsAtNight;

  /// Si lo que se quería editar ya no existe.
  final bool isMissing;

  bool get isNew => entry == null;
  bool get isDirty => draft != original;
  bool get canSave => forecast is! ForecastPast;

  @override
  List<Object?> get props => <Object?>[
    draft,
    original,
    minute,
    today,
    forecast,
    entry,
    day,
    nightHours,
    alertsAtNight,
    isMissing,
  ];
}

/// Crea algo nuevo o edita la vez de [day] de [itemId].
class AgendaEditCubit extends Cubit<AgendaEditState> {
  AgendaEditCubit(this._dependencies, {String? itemId, DateTime? day})
    : super(_initial(_dependencies, itemId, day)) {
    _subscription = _dependencies.service.changes.listen(
      (AgendaBoard _) => _emitWith(state.draft),
    );
  }

  final AgendaDependencies _dependencies;
  late final StreamSubscription<AgendaBoard> _subscription;

  static AgendaEditState _initial(
    AgendaDependencies dependencies,
    String? itemId,
    DateTime? day,
  ) {
    final AgendaBoard board = dependencies.service.current;
    final AgendaEntry? entry = itemId == null ? null : board.entryOf(itemId);
    final DateTime localNow = dependencies.wallClock.toLocal(
      dependencies.clock.nowUtc(),
    );
    final DateTime editedDay = day ?? board.today;
    final AgendaDraft draft = entry == null
        ? AgendaDraft.fresh(localNow)
        : AgendaDraft.of(entry.item, editedDay);
    return _state(
      dependencies,
      draft: draft,
      original: draft,
      entry: entry,
      day: entry == null ? null : editedDay,
      isMissing: itemId != null && entry == null,
    );
  }

  static AgendaEditState _state(
    AgendaDependencies dependencies, {
    required AgendaDraft draft,
    required AgendaDraft original,
    required AgendaEntry? entry,
    required DateTime? day,
    bool isMissing = false,
  }) {
    final AgendaBoard board = dependencies.service.current;
    final NightHours? hours = board.nightHours;
    final AgendaOccurrence occurrence = AgendaOccurrence.on(
      draft.day,
      draft.toItem('-', placeholderName: '-'),
      dependencies.wallClock,
    );
    final DateTime? alertAt = occurrence.alertAt;
    final bool alertsAtNight =
        hours != null &&
        alertAt != null &&
        hours.includes(
          AgendaFormat.localTime(alertAt, dependencies.wallClock).minutesOfDay,
        );
    return AgendaEditState(
      draft: draft,
      original: original,
      minute: board.minute,
      today: board.today,
      forecast: _forecast(
        dependencies,
        draft,
        entry,
        day,
        isSilent: alertsAtNight && !draft.soundsAtNight,
      ),
      entry: entry,
      day: day,
      nightHours: hours,
      alertsAtNight: alertsAtNight,
      isMissing: isMissing,
    );
  }

  static AgendaForecast _forecast(
    AgendaDependencies dependencies,
    AgendaDraft draft,
    AgendaEntry? entry,
    DateTime? day, {
    required bool isSilent,
  }) {
    final DateTime now = dependencies.clock.nowUtc();
    final AgendaEntry preview = dependencies.editor.preview(
      draft,
      entry: entry,
      day: day,
    );
    if (preview.isOver(now, dependencies.wallClock)) {
      return const ForecastPast();
    }
    if (preview.item.alert == AgendaAlert.none) {
      return const ForecastNoAlert();
    }
    final AgendaRing? ring = preview.nextRing(now, dependencies.wallClock);
    return ring == null
        ? const ForecastAlertPast()
        : ForecastRings(ring.at, isSilent: isSilent);
  }

  void _emitWith(AgendaDraft draft) {
    if (!isClosed) {
      emit(
        _state(
          _dependencies,
          draft: draft,
          original: state.original,
          entry: state.entry,
          day: state.day,
          isMissing: state.isMissing,
        ),
      );
    }
  }

  /// Cuándo avisaría con [alert], para 10.8.
  AgendaForecast forecastWith(AgendaAlert alert) => _state(
    _dependencies,
    draft: state.draft.copyWith(alert: alert),
    original: state.original,
    entry: state.entry,
    day: state.day,
  ).forecast;

  void setKind(AgendaKind kind) => _emitWith(state.draft.copyWith(kind: kind));

  void setName(String name) => _emitWith(state.draft.copyWith(name: name));

  /// La hora del recordatorio o a la que empieza el evento.
  void setTime(AgendaTime time) => _emitWith(state.draft.startingAt(time));

  void setHours(AgendaTime start, AgendaTime end) =>
      _emitWith(state.draft.copyWith(time: start, endTime: end));

  void setAllDay(bool allDay) => _emitWith(state.draft.withAllDay(allDay));

  void setAlert(AgendaAlert alert) =>
      _emitWith(state.draft.copyWith(alert: alert));

  void setSoundsAtNight(bool value) =>
      _emitWith(state.draft.copyWith(soundsAtNight: value));

  void setRepeat(AgendaRepeat repeat) =>
      _emitWith(state.draft.on(state.draft.day, repeat));

  /// Al editar una serie, el día no salta al primero que toca: puede ser para
  /// mover solo esta vez.
  void setDay(DateTime day) {
    final AgendaDraft draft = state.draft;
    _emitWith(
      state.isNew ? draft.on(day, draft.repeat) : draft.copyWith(day: day),
    );
  }

  /// Si al guardar hay que preguntar «Solo este día» o «Toda la serie». No, si
  /// cambia la repetición, que es de la serie, o si esta vez ya no serviría de
  /// nada con lo elegido.
  bool get asksOnSave {
    final AgendaEntry? entry = state.entry;
    if (entry == null ||
        !entry.item.isRepeating ||
        state.draft.repeat != entry.item.repeat) {
      return false;
    }
    final AgendaEntry single = _dependencies.editor.preview(
      state.draft.copyWith(repeat: const NeverRepeats()),
    );
    final bool movesTime = !state.draft.hasSameMomentAs(state.original);
    return !movesTime ||
        !single.isOver(_dependencies.clock.nowUtc(), _dependencies.wallClock);
  }

  Future<void> save({bool onlyDay = false}) async {
    final AgendaEntry? entry = state.entry;
    final DateTime? day = state.day;
    if (entry == null || day == null) {
      await _dependencies.editor.create(state.draft);
    } else if (onlyDay) {
      await _dependencies.editor.changeOnlyDay(entry, day, state.draft);
    } else {
      await _dependencies.editor.changeAll(entry, day, state.draft);
    }
  }

  Future<void> delete({bool onlyDay = false}) async {
    final AgendaEntry? entry = state.entry;
    final DateTime? day = state.day;
    if (entry != null && day != null) {
      await _dependencies.service.delete(entry.item.id, day, onlyDay: onlyDay);
    }
  }

  @override
  Future<void> close() {
    // Sin esperarla: con el reloj simulado de testWidgets no termina.
    unawaited(_subscription.cancel());
    return super.close();
  }
}
