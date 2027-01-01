import 'package:clock_domain/clock_domain.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:design_system/design_system.dart';
import 'package:settings_contract/settings_contract.dart';

import '../../i18n/strings.g.dart';
import '../clock_routes.dart';
import 'clock_format.dart';

/// Lo que el reloj publica para sí mismo y para la app: el bloque «22:30 ·
/// Modo noche» mientras se acerca la noche (02.4a, 02.4b).
abstract final class ClockAmbient {
  /// El horario de noche en Ajustes (08.1): «De 22:30 a 6:45».
  static SettingsSummary settingsSummary(NightSchedule schedule) =>
      SettingsSummary(
        clockStrings.clock.nightSchedule.summary(
          start: ClockFormat.localTime(schedule.start),
          end: ClockFormat.localTime(schedule.end),
        ),
      );

  static const String sourceId = 'clock';

  /// Detrás de la alarma (11): a la derecha si las dos se ven.
  static const int nightModePriority = 12;

  static List<AmbientStatus> statuses({
    required NightPhase phase,
    required WallClock wallClock,
  }) {
    final DateTime? startsAt = phase.nightStartsAt;
    if (phase.stage != NightStage.dusk || startsAt == null) {
      return const <AmbientStatus>[];
    }
    final ClockTranslations$clock$nightMode$es nightModeStrings =
        clockStrings.clock.nightMode;
    final DateTime local = wallClock.toLocal(startsAt);
    return <AmbientStatus>[
      AmbientStatus(
        id: 'clock.nightMode',
        sourceId: sourceId,
        icon: AppIcons.moon.iconData,
        label: ClockFormat.short(local),
        detail: nightModeStrings.status,
        semanticLabel: nightModeStrings.statusSemantic(
          time: ClockFormat.withArticle(local),
        ),
        priority: nightModePriority,
        route: ClockRoutes.nightSchedule,
      ),
    ];
  }
}
