import 'package:alarm_domain/alarm_domain.dart';
import 'package:core_utils/core_utils.dart';
import 'package:equatable/equatable.dart';

import '../alarm_sound.dart';
import 'sync_alarm_schedule.dart';

/// Lo que se edita de una alarma en 03.3.
class AlarmDraft {
  const AlarmDraft({
    required this.time,
    this.label = '',
    this.repeat = const <Weekday>{},
    this.soundId = 'sunrise',
    this.rise = const Duration(minutes: 1),
    this.snooze = const Duration(minutes: 10),
    this.maxSnoozes = 3,
    this.vibrate = true,
  });

  /// Lo editable de [alarm].
  factory AlarmDraft.of(Alarm alarm) => AlarmDraft(
    time: alarm.time,
    label: alarm.label,
    repeat: alarm.repeat,
    soundId: alarm.soundId,
    rise: alarm.rise,
    snooze: alarm.snooze,
    maxSnoozes: alarm.maxSnoozes,
    vibrate: alarm.vibrate,
  );

  final AlarmTime time;
  final String label;
  final Set<Weekday> repeat;
  final String soundId;
  final Duration rise;
  final Duration snooze;
  final int maxSnoozes;
  final bool vibrate;
}

/// Crea una alarma activa con un UUID nuevo y la programa. Devuelve la
/// alarma creada.
class CreateAlarm {
  CreateAlarm(this._repository, this._ids, this._sync);

  final AlarmRepository _repository;
  final IdGenerator _ids;
  final SyncAlarmSchedule _sync;

  Future<Alarm> call(AlarmDraft draft) async {
    final Alarm alarm = Alarm(
      id: _ids.newId(),
      time: draft.time,
      label: draft.label.trim(),
      repeat: draft.repeat,
      soundId: AlarmSounds.byId(draft.soundId).id,
      rise: draft.rise,
      snooze: draft.snooze,
      maxSnoozes: draft.maxSnoozes,
      vibrate: draft.vibrate,
    );
    await _repository.saveAlarm(alarm);
    await _sync();
    return alarm;
  }
}

/// Guarda los cambios de una alarma, la activa (editar es querer que suene) y
/// la reprograma. Lanza [StateError] si ya no existe.
class UpdateAlarm {
  UpdateAlarm(this._repository, this._sync);

  final AlarmRepository _repository;
  final SyncAlarmSchedule _sync;

  Future<Alarm> call(String id, AlarmDraft draft) async {
    final Alarm? current = await _repository.getAlarm(id);
    if (current == null) {
      throw StateError('No existe la alarma $id');
    }
    final Alarm updated = current.copyWith(
      time: draft.time,
      label: draft.label.trim(),
      repeat: draft.repeat,
      soundId: AlarmSounds.byId(draft.soundId).id,
      rise: draft.rise,
      snooze: draft.snooze,
      maxSnoozes: draft.maxSnoozes,
      vibrate: draft.vibrate,
      enabled: true,
    );
    await _repository.saveAlarm(updated);
    await _sync();
    return updated;
  }
}

/// Activa o desactiva una alarma. Sin ella no hace nada.
class SetAlarmEnabled {
  SetAlarmEnabled(this._repository, this._sync);

  final AlarmRepository _repository;
  final SyncAlarmSchedule _sync;

  Future<void> call(String id, {required bool enabled}) async {
    final Alarm? alarm = await _repository.getAlarm(id);
    if (alarm == null || alarm.enabled == enabled) {
      return;
    }
    await _repository.saveAlarm(alarm.copyWith(enabled: enabled));
    await _sync();
  }
}

/// Una alarma recién eliminada, que aún se puede recuperar.
class DeletedAlarm extends Equatable {
  const DeletedAlarm({required this.alarm, required this.at, this.session});

  final Alarm alarm;

  /// Cuándo se eliminó, en UTC.
  final DateTime at;

  /// Su posposición, si estaba pospuesta: también se recupera.
  final AlarmSession? session;

  /// Cuándo deja de poder recuperarse, en UTC.
  DateTime get expiresAt => at.add(DeletedAlarms.undoWindow);

  @override
  List<Object?> get props => <Object?>[alarm, at, session];
}

/// Las alarmas que aún se pueden recuperar. Solo viven en memoria.
class DeletedAlarms {
  /// Lo que dura «Deshacer», igual que en la agenda.
  static const Duration undoWindow = Duration(seconds: 5);

  List<DeletedAlarm> _items = const <DeletedAlarm>[];

  /// Las que se pueden recuperar en [now].
  List<DeletedAlarm> at(DateTime now) => <DeletedAlarm>[
    ..._items.where((DeletedAlarm item) => now.isBefore(item.expiresAt)),
  ];

  void add(DeletedAlarm item) => _items = <DeletedAlarm>[...at(item.at), item];

  /// Saca [item] y dice si seguía ahí: un segundo toque no la repone otra vez.
  bool take(DeletedAlarm item) {
    final bool isThere = _items.contains(item);
    _items = <DeletedAlarm>[
      ..._items.where((DeletedAlarm other) => other != item),
    ];
    return isThere;
  }
}

/// Borra una alarma (y su sesión) y la quita de Android. Se puede recuperar
/// unos segundos con [RestoreAlarm].
class DeleteAlarm {
  DeleteAlarm(this._repository, this._sync, this._deleted, this._clock);

  final AlarmRepository _repository;
  final SyncAlarmSchedule _sync;
  final DeletedAlarms _deleted;
  final Clock _clock;

  Future<void> call(String id) async {
    final Alarm? alarm = await _repository.getAlarm(id);
    if (alarm != null) {
      final AlarmSession? session = await _repository.getSession();
      // Antes de borrarla: la lista se entera por el repositorio.
      _deleted.add(
        DeletedAlarm(
          alarm: alarm,
          at: _clock.nowUtc(),
          session: session?.alarmId == id ? session : null,
        ),
      );
    }
    await _repository.deleteAlarm(id);
    await _sync();
  }
}

/// «Deshacer»: devuelve una alarma eliminada tal como estaba, con su
/// posposición si aún no ha pasado, y la vuelve a programar.
class RestoreAlarm {
  RestoreAlarm(this._repository, this._sync, this._deleted, this._clock);

  final AlarmRepository _repository;
  final SyncAlarmSchedule _sync;
  final DeletedAlarms _deleted;
  final Clock _clock;

  Future<void> call(DeletedAlarm deleted) async {
    if (!_deleted.take(deleted)) {
      return;
    }
    await _repository.saveAlarm(deleted.alarm);
    final AlarmSession? session = deleted.session;
    final bool isStillSnoozed =
        session?.snoozedUntil?.isAfter(_clock.nowUtc()) ?? false;
    if (isStillSnoozed && await _repository.getSession() == null) {
      await _repository.saveSession(session);
    }
    await _sync();
  }
}

/// Una alarma de la lista con su próxima vez.
class AlarmListEntry {
  const AlarmListEntry({required this.alarm, required this.nextRing});

  final Alarm alarm;

  /// En UTC; `null` si está desactivada.
  final DateTime? nextRing;
}

/// Las alarmas por hora, con su próxima vez calculada en [now].
class GetAlarmEntries {
  GetAlarmEntries(this._wallClock);

  final WallClock _wallClock;

  List<AlarmListEntry> call(List<Alarm> alarms, DateTime now) =>
      <AlarmListEntry>[
        for (final Alarm alarm in alarms)
          AlarmListEntry(
            alarm: alarm,
            nextRing: NextRing.after(alarm, now, _wallClock),
          ),
      ];
}
