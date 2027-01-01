import 'package:core_alarm_scheduler/core_alarm_scheduler.dart';
import 'package:core_utils/core_utils.dart';
import 'package:kitchen_timer_domain/kitchen_timer_domain.dart';

import '../kitchen_sound.dart';

/// Textos de la notificación del sistema para [timer] (título, cuerpo y botón
/// que lo detiene), ya traducidos. Los pone la capa de presentación.
typedef KitchenNotificationTexts =
    ({String title, String? body, String? stop}) Function(KitchenTimer timer);

/// Ids con los que los temporizadores se programan en el `AlarmScheduler`
/// que comparten con la alarma: llevan un prefijo propio para no tocar nunca
/// lo que programa otro plugin.
abstract final class KitchenScheduleIds {
  static const String prefix = 'kitchen_timer:';

  static String of(String timerId) => '$prefix$timerId';

  /// El id del temporizador de [scheduledId], o `null` si no es de la cocina.
  static String? timerIdOf(String scheduledId) => scheduledId.startsWith(prefix)
      ? scheduledId.substring(prefix.length)
      : null;
}

/// Pone lo programado en Android de acuerdo con lo guardado: cada temporizador
/// en marcha suena a su hora de fin aunque la app muera; los que están en
/// pausa o ya no existen se cancelan, y los que suenan sin existir se
/// detienen. Los que ya terminaron no se tocan: están sonando (o sonaron).
///
/// Solo mira los ids de la cocina ([KitchenScheduleIds]). Se ejecuta al
/// arrancar y tras cada cambio. Es idempotente.
class SyncTimerSchedule {
  SyncTimerSchedule({
    required KitchenTimerRepository repository,
    required AlarmScheduler scheduler,
    required Clock clock,
    required KitchenNotificationTexts texts,
  }) : _repository = repository,
       _scheduler = scheduler,
       _clock = clock,
       _texts = texts;

  final KitchenTimerRepository _repository;
  final AlarmScheduler _scheduler;
  final Clock _clock;
  final KitchenNotificationTexts _texts;

  Future<void> call() async {
    final DateTime now = _clock.nowUtc();
    final Map<String, KitchenTimer> timers = <String, KitchenTimer>{
      for (final KitchenTimer timer in await _repository.getTimers())
        timer.id: timer,
    };
    for (final KitchenTimer timer in timers.values) {
      final DateTime? endsAt = timer.endsAt;
      if (endsAt != null && endsAt.isAfter(now)) {
        final ({String title, String? body, String? stop}) text = _texts(timer);
        await _scheduler.schedule(
          ScheduledAlarm(
            id: KitchenScheduleIds.of(timer.id),
            at: endsAt,
            title: text.title,
            body: text.body,
            stopLabel: text.stop,
            soundAsset: KitchenSound.asset,
          ),
        );
      }
    }
    for (final ScheduledAlarm scheduled in await _scheduler.scheduled()) {
      final String? timerId = KitchenScheduleIds.timerIdOf(scheduled.id);
      if (timerId != null && (timers[timerId]?.isPaused ?? true)) {
        await _scheduler.cancel(scheduled.id);
      }
    }
    for (final ScheduledAlarm ringing
        in await _scheduler.watchRinging().first) {
      final String? timerId = KitchenScheduleIds.timerIdOf(ringing.id);
      if (timerId != null && !timers.containsKey(timerId)) {
        await _scheduler.stop(ringing.id);
        await _scheduler.cancel(ringing.id);
      }
    }
  }
}
