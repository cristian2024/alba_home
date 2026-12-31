import 'package:core_contracts/core_contracts.dart';
import 'package:design_system/design_system.dart';
import 'package:kitchen_timer_domain/kitchen_timer_domain.dart';
import 'package:wall_clock/wall_clock.dart';

import '../../domain/kitchen_timer_service.dart';
import '../../i18n/strings.g.dart';
import '../kitchen_routes.dart';
import 'kitchen_format.dart';

/// Prioridades de la cocina: menor número, más prioridad.
abstract final class KitchenPriorities {
  /// 2 · Temporizador terminado, a pantalla completa (09.2). Su bloque va con
  /// la misma prioridad.
  static const int finished = 2;

  /// Un temporizador en marcha, como bloque normal: delante de la próxima
  /// alarma (11), que puede esperar.
  static const int running = 10;

  /// Uno en pausa, detrás de la próxima alarma.
  static const int paused = 12;
}

/// Ids de los avisos, los bloques y las acciones, para
/// `AmbientAlertSource.onAction`.
abstract final class KitchenAmbientIds {
  static const String finished = 'kitchen.finished';
  static const String addMinute = 'add_minute';
  static const String stop = 'stop';
  static const String stopAll = 'stop_all';

  static String block(String timerId) => 'kitchen.timer.$timerId';
}

/// Lo que la cocina publica para el reloj: un bloque por temporizador y el
/// aviso de los terminados, como datos ya traducidos.
abstract final class KitchenAmbient {
  static const String sourceId = 'kitchen_timer';

  static KitchenTranslations$kitchen$es get _strings => kitchenStrings.kitchen;

  /// Un bloque por temporizador («8:24 · Pasta»): los terminados primero, luego
  /// los que están en marcha y al final los que están en pausa. Tocarlo abre
  /// la cocina.
  static List<AmbientStatus> statuses(KitchenSnapshot snapshot) {
    final KitchenTranslations$kitchen$block$es blockStrings = _strings.block;
    final DateTime now = snapshot.now;
    return <AmbientStatus>[
      for (final KitchenTimer timer in snapshot.timers)
        switch (timer.status(now)) {
          KitchenTimerStatus.finished => AmbientStatus(
            id: KitchenAmbientIds.block(timer.id),
            sourceId: sourceId,
            icon: AppIcons.timer.iconData,
            label: KitchenFormat.compact(Duration.zero),
            detail: KitchenFormat.name(timer.name),
            semanticLabel: KitchenFormat.readyTitle(timer.name),
            priority: KitchenPriorities.finished,
            urgency: AmbientUrgency.warning,
            route: KitchenRoutes.base,
          ),
          KitchenTimerStatus.running => AmbientStatus(
            id: KitchenAmbientIds.block(timer.id),
            sourceId: sourceId,
            icon: AppIcons.timer.iconData,
            label: KitchenFormat.compact(timer.remaining(now)),
            detail: KitchenFormat.name(timer.name),
            semanticLabel: blockStrings.semantic(
              name: KitchenFormat.name(timer.name),
              remaining: KitchenFormat.spoken(timer.remaining(now)),
            ),
            priority: KitchenPriorities.running,
            route: KitchenRoutes.base,
          ),
          KitchenTimerStatus.paused => AmbientStatus(
            id: KitchenAmbientIds.block(timer.id),
            sourceId: sourceId,
            icon: AppIcons.pause.iconData,
            label: KitchenFormat.compact(timer.remaining(now)),
            detail: KitchenFormat.name(timer.name),
            semanticLabel: blockStrings.pausedSemantic(
              name: KitchenFormat.name(timer.name),
              remaining: KitchenFormat.spoken(timer.remaining(now)),
            ),
            priority: KitchenPriorities.paused,
            route: KitchenRoutes.base,
          ),
        },
    ];
  }

  /// Los terminados, como un solo aviso a pantalla completa con la ruta de
  /// 05.5 (uno) o 05.6 (varios). De noche se muestra igual (09.2).
  static List<AmbientAlert> alerts(
    KitchenSnapshot snapshot,
    WallClock wallClock,
  ) {
    final List<KitchenTimer> finished = snapshot.finished;
    if (finished.isEmpty) {
      return const <AmbientAlert>[];
    }
    final KitchenTranslations$kitchen$finished$es finishedStrings =
        _strings.finished;
    final bool single = finished.length == 1;
    return <AmbientAlert>[
      AmbientAlert(
        id: KitchenAmbientIds.finished,
        sourceId: sourceId,
        priority: KitchenPriorities.finished,
        presentation: AmbientAlertPresentation.fullScreen,
        urgency: AmbientUrgency.warning,
        icon: single ? AppIcons.timer.iconData : AppIcons.bellRing.iconData,
        title: single
            ? KitchenFormat.readyTitle(finished.single.name)
            : KitchenFormat.finishedCount(finished.length),
        message: single
            ? KitchenFormat.finishedMessage(finished.single, wallClock)
            : (finished.length == 2
                  ? finishedStrings.hintTwo
                  : finishedStrings.hintMany),
        actions: single
            ? <AmbientAlertAction>[
                AmbientAlertAction(
                  id: KitchenAmbientIds.addMinute,
                  label: finishedStrings.addMinute,
                ),
                AmbientAlertAction(
                  id: KitchenAmbientIds.stop,
                  label: finishedStrings.stop,
                  isPrimary: true,
                ),
              ]
            : <AmbientAlertAction>[
                AmbientAlertAction(
                  id: KitchenAmbientIds.stopAll,
                  label: finished.length == 2
                      ? finishedStrings.stopTwo
                      : finishedStrings.stopAll,
                  isPrimary: true,
                ),
              ],
        route: KitchenRoutes.finished,
      ),
    ];
  }
}
