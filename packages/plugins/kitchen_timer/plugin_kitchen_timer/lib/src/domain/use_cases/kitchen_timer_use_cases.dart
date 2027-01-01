import 'package:core_alarm_scheduler/core_alarm_scheduler.dart';
import 'package:core_utils/core_utils.dart';
import 'package:kitchen_timer_domain/kitchen_timer_domain.dart';

import 'sync_timer_schedule.dart';

/// Lo que se añade con «+1 min».
const Duration kitchenExtraTime = Duration(minutes: 1);

/// Empieza un temporizador de [duration] llamado [name] y, si tiene nombre,
/// lo guarda (o lo actualiza) como tiempo guardado.
class StartTimer {
  StartTimer(this._repository, this._ids, this._clock, this._sync);

  final KitchenTimerRepository _repository;
  final IdGenerator _ids;
  final Clock _clock;
  final SyncTimerSchedule _sync;

  Future<KitchenTimer> call({
    required String name,
    required Duration duration,
  }) async {
    final DateTime now = _clock.nowUtc();
    final String trimmed = name.trim();
    final KitchenTimer timer = KitchenTimer.start(
      id: _ids.newId(),
      name: trimmed,
      duration: duration,
      now: now,
    );
    await _repository.saveTimer(timer);
    if (trimmed.isNotEmpty) {
      final List<SavedTime> saved = await _repository.getSavedTimes();
      final SavedTime? existing = saved
          .where((SavedTime time) => time.isNamed(trimmed))
          .firstOrNull;
      await _repository.saveSavedTime(
        existing?.usedFor(duration, now) ??
            SavedTime(
              id: _ids.newId(),
              name: trimmed,
              duration: duration,
              lastUsedAt: now,
            ),
      );
    }
    await _sync();
    return timer;
  }
}

/// Empieza el tiempo guardado [time] y lo marca como el más reciente.
class StartSavedTime {
  StartSavedTime(this._start);

  final StartTimer _start;

  Future<KitchenTimer> call(SavedTime time) =>
      _start(name: time.name, duration: time.duration);
}

/// Pone los tiempos guardados la primera vez, si no hay ninguno: los de 05.1
/// con los nombres en el idioma de la app, el primero como el más reciente y
/// todos antes de ahora, para que lo que se empiece después vaya delante.
class SeedSavedTimes {
  SeedSavedTimes(this._repository, this._ids, this._clock);

  final KitchenTimerRepository _repository;
  final IdGenerator _ids;
  final Clock _clock;

  Future<void> call(List<({String name, Duration duration})> defaults) async {
    if (await _repository.savedTimesSeeded()) {
      return;
    }
    // Una instalación de antes de recordarlo ya los tiene.
    if ((await _repository.getSavedTimes()).isNotEmpty) {
      await _repository.markSavedTimesSeeded();
      return;
    }
    final DateTime now = _clock.nowUtc();
    for (int index = 0; index < defaults.length; index++) {
      await _repository.saveSavedTime(
        SavedTime(
          id: _ids.newId(),
          name: defaults[index].name,
          duration: defaults[index].duration,
          lastUsedAt: now.subtract(Duration(seconds: index + 1)),
        ),
      );
    }
    await _repository.markSavedTimesSeeded();
  }
}

/// Cambia el nombre y la duración del tiempo guardado [id]. Si ya había
/// otro con ese nombre, se queda solo este (no puede haber dos fichas
/// «Arroz»). Devuelve `false` si el tiempo ya no existe.
class EditSavedTime {
  EditSavedTime(this._repository);

  final KitchenTimerRepository _repository;

  Future<bool> call(
    String id, {
    required String name,
    required Duration duration,
  }) async {
    final List<SavedTime> saved = await _repository.getSavedTimes();
    final SavedTime? time = saved
        .where((SavedTime time) => time.id == id)
        .firstOrNull;
    if (time == null) {
      return false;
    }
    for (final SavedTime other in saved) {
      if (other.id != id && other.isNamed(name)) {
        await _repository.deleteSavedTime(other.id);
      }
    }
    await _repository.saveSavedTime(
      time.edited(name: name, duration: duration),
    );
    return true;
  }
}

/// Borra el tiempo guardado [id]. Los temporizadores que ya cuentan con su
/// nombre siguen igual.
class DeleteSavedTime {
  DeleteSavedTime(this._repository);

  final KitchenTimerRepository _repository;

  Future<void> call(String id) => _repository.deleteSavedTime(id);
}

/// Cambia el temporizador [id] con [change] y vuelve a programarlo. Si ya no
/// existe, no hace nada.
class _UpdateTimer {
  _UpdateTimer(this._repository, this._clock, this._sync);

  final KitchenTimerRepository _repository;
  final Clock _clock;
  final SyncTimerSchedule _sync;

  Future<KitchenTimer?> call(
    String id,
    KitchenTimer Function(KitchenTimer timer, DateTime now) change,
  ) async {
    final KitchenTimer? timer = await _repository.getTimer(id);
    if (timer == null) {
      return null;
    }
    final KitchenTimer changed = change(timer, _clock.nowUtc());
    await _repository.saveTimer(changed);
    await _sync();
    return changed;
  }
}

/// Pausa el temporizador [id]: deja de contar y deja de estar programado.
class PauseTimer {
  PauseTimer(
    KitchenTimerRepository repository,
    Clock clock,
    SyncTimerSchedule sync,
  ) : _update = _UpdateTimer(repository, clock, sync);

  final _UpdateTimer _update;

  Future<KitchenTimer?> call(String id) =>
      _update(id, (KitchenTimer timer, DateTime now) => timer.pause(now));
}

/// Sigue con el temporizador [id] desde lo que le quedaba.
class ResumeTimer {
  ResumeTimer(
    KitchenTimerRepository repository,
    Clock clock,
    SyncTimerSchedule sync,
  ) : _update = _UpdateTimer(repository, clock, sync);

  final _UpdateTimer _update;

  Future<KitchenTimer?> call(String id) =>
      _update(id, (KitchenTimer timer, DateTime now) => timer.resume(now));
}

/// «+1 min» al temporizador [id]. Si estaba terminado y sonando, vuelve a
/// contar un minuto y deja de sonar (programar el mismo id lo sustituye).
class AddMinute {
  AddMinute(
    KitchenTimerRepository repository,
    Clock clock,
    SyncTimerSchedule sync,
  ) : _update = _UpdateTimer(repository, clock, sync);

  final _UpdateTimer _update;

  Future<KitchenTimer?> call(String id) => _update(
    id,
    (KitchenTimer timer, DateTime now) => timer.add(kitchenExtraTime, now),
  );
}

/// Quita el temporizador [id] (detenido, o terminado y dado por visto): lo
/// borra, deja de sonar y deja de estar programado. Devuelve el que había,
/// para poder deshacerlo, o `null` si ya no existía.
class RemoveTimer {
  RemoveTimer(this._repository, this._scheduler, this._sync);

  final KitchenTimerRepository _repository;
  final AlarmScheduler _scheduler;
  final SyncTimerSchedule _sync;

  Future<KitchenTimer?> call(String id) async {
    final KitchenTimer? timer = await _repository.getTimer(id);
    if (timer == null) {
      return null;
    }
    await _repository.deleteTimer(id);
    final String scheduledId = KitchenScheduleIds.of(id);
    await _scheduler.stop(scheduledId);
    await _scheduler.cancel(scheduledId);
    await _sync();
    return timer;
  }
}

/// Quita todos los temporizadores terminados («Parar los dos»).
class RemoveFinishedTimers {
  RemoveFinishedTimers(this._repository, this._clock, this._remove);

  final KitchenTimerRepository _repository;
  final Clock _clock;
  final RemoveTimer _remove;

  Future<void> call() async {
    final DateTime now = _clock.nowUtc();
    for (final KitchenTimer timer in await _repository.getTimers()) {
      if (timer.status(now) == KitchenTimerStatus.finished) {
        await _remove(timer.id);
      }
    }
  }
}

/// «Deshacer» tras detener: vuelve a poner [timer] tal como estaba.
class RestoreTimer {
  RestoreTimer(this._repository, this._sync);

  final KitchenTimerRepository _repository;
  final SyncTimerSchedule _sync;

  Future<void> call(KitchenTimer timer) async {
    await _repository.saveTimer(timer);
    await _sync();
  }
}
