import 'package:alarm_contract/alarm_contract.dart';
import 'package:battery_guard_domain/battery_guard_domain.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:design_system/design_system.dart';
import 'package:settings_contract/settings_contract.dart';
import 'package:wall_clock/wall_clock.dart';

import '../../domain/battery_guard_service.dart';
import '../../i18n/strings.g.dart';
import '../battery_guard_routes.dart';
import 'battery_format.dart';

/// Prioridades de la batería en la tabla de 09.2: menor número, más
/// prioridad.
abstract final class BatteryPriorities {
  static const int critical = 3;
  static const int notEnoughForAlarm = 6;
  static const int hot = 7;
  static const int low = 8;
  static const int high = 9;

  static int of(BatteryWarningKind kind) => switch (kind) {
    BatteryWarningKind.critical => critical,
    BatteryWarningKind.notEnoughForAlarm => notEnoughForAlarm,
    BatteryWarningKind.hot => hot,
    BatteryWarningKind.low => low,
    BatteryWarningKind.high => high,
  };
}

/// El icono de la batería según la carga, en el bloque del nivel y en los
/// banners de «no llega a la alarma» y batería baja: una, dos o tres rayas.
/// La crítica lleva [AppIcons.batteryAlert].
abstract final class BatteryLevelIcons {
  /// Desde aquí, dos rayas.
  static const int mediumFrom = 34;

  /// Desde aquí, tres rayas.
  static const int fullFrom = 67;

  static AppIconData of(int level) {
    if (level >= fullFrom) {
      return AppIcons.batteryFull;
    }
    if (level >= mediumFrom) {
      return AppIcons.batteryMedium;
    }
    return AppIcons.batteryLow;
  }
}

/// Ids de los avisos, los bloques y la acción, para
/// `AmbientAlertSource.onAction`.
abstract final class BatteryAmbientIds {
  static const String level = 'battery.level';
  static const String temperature = 'battery.temperature';
  static const String alarmAtRisk = 'battery.alarm_at_risk';
  static const String acknowledge = 'acknowledge';

  static String alert(BatteryWarningKind kind) => 'battery.${kind.name}';

  /// El tipo del aviso [alertId], o `null` si no es de la batería.
  static BatteryWarningKind? kindOf(String alertId) {
    for (final BatteryWarningKind kind in BatteryWarningKind.values) {
      if (alert(kind) == alertId) {
        return kind;
      }
    }
    return null;
  }
}

/// Lo que la batería publica para el reloj: bloques junto a la hora y
/// avisos, como datos ya traducidos.
abstract final class BatteryAmbient {
  static const String sourceId = 'battery_guard';

  static BatteryTranslations$battery$es get _strings => batteryStrings.battery;

  /// Los umbrales en Ajustes (08.1): «Baja al 20 %, alta al 80 %».
  static SettingsSummary settingsSummary(BatteryThresholds thresholds) =>
      SettingsSummary(
        _strings.settings.summary(
          low: BatteryFormat.percent(thresholds.low),
          high: BatteryFormat.percent(thresholds.high),
        ),
      );

  /// Los bloques de los avisos activos, aceptados o no. «No llega a la
  /// alarma» pone la alarma «En riesgo» y el nivel con su misma prioridad,
  /// para que quepan los dos y tapen el bloque normal de la alarma (07.5).
  /// La carga alta no tiene bloque. La alarma «En riesgo» lleva a la lista de
  /// alarmas, como el bloque de la alarma al que tapa.
  static List<AmbientStatus> statuses(
    BatteryGuardSnapshot snapshot,
    WallClock wallClock,
  ) {
    final BatteryTranslations$battery$block$es blockStrings = _strings.block;
    final BatteryWarning? critical = snapshot.warning(
      BatteryWarningKind.critical,
    );
    final BatteryWarning? notEnough = snapshot.warning(
      BatteryWarningKind.notEnoughForAlarm,
    );
    final BatteryWarning? hot = snapshot.warning(BatteryWarningKind.hot);
    final BatteryWarning? low = snapshot.warning(BatteryWarningKind.low);
    final BatteryWarning? levelWarning = critical ?? notEnough ?? low;
    final DateTime? alarmAt = notEnough?.alarmAt;
    return <AmbientStatus>[
      if (alarmAt != null)
        AmbientStatus(
          id: BatteryAmbientIds.alarmAtRisk,
          sourceId: sourceId,
          icon: AppIcons.alarm.iconData,
          label: BatteryFormat.time(alarmAt, wallClock),
          detail: blockStrings.atRisk,
          semanticLabel: blockStrings.atRiskSemantic(
            time: BatteryFormat.clock(alarmAt, wallClock),
          ),
          priority: BatteryPriorities.notEnoughForAlarm,
          urgency: AmbientUrgency.warning,
          route: AlarmPublicRoutes.alarms,
        ),
      if (levelWarning != null)
        AmbientStatus(
          id: BatteryAmbientIds.level,
          sourceId: sourceId,
          icon: levelWarning.kind == BatteryWarningKind.critical
              ? AppIcons.batteryAlert.iconData
              : BatteryLevelIcons.of(levelWarning.level).iconData,
          label: BatteryFormat.percent(levelWarning.level),
          detail: blockStrings.battery,
          semanticLabel: blockStrings.levelSemantic(
            level: BatteryFormat.percent(levelWarning.level),
          ),
          priority: BatteryPriorities.of(levelWarning.kind),
          urgency: levelWarning.kind == BatteryWarningKind.critical
              ? AmbientUrgency.urgent
              : AmbientUrgency.warning,
          route: BatteryGuardRoutes.settings,
        ),
      if (hot != null)
        AmbientStatus(
          id: BatteryAmbientIds.temperature,
          sourceId: sourceId,
          icon: AppIcons.thermometer.iconData,
          label: BatteryFormat.celsius(hot.temperatureCelsius ?? 0),
          detail: blockStrings.phone,
          semanticLabel: blockStrings.temperatureSemantic(
            temperature: BatteryFormat.celsius(hot.temperatureCelsius ?? 0),
          ),
          priority: BatteryPriorities.hot,
          urgency: AmbientUrgency.warning,
          route: BatteryGuardRoutes.settings,
        ),
    ];
  }

  /// Los avisos aún no aceptados: la crítica a pantalla completa y el resto
  /// como banners. De noche esperan la batería baja y la carga alta.
  static List<AmbientAlert> alerts(
    BatteryGuardSnapshot snapshot,
    WallClock wallClock,
  ) {
    final DateTime? nextAlarmAt = snapshot.nextAlarm?.ringsAt;
    final String? alarmTime = nextAlarmAt == null
        ? null
        : BatteryFormat.clock(nextAlarmAt, wallClock);
    return <AmbientAlert>[
      for (final BatteryWarning warning in snapshot.warnings)
        if (!warning.acknowledged) _alert(warning, alarmTime, wallClock),
    ];
  }

  static AmbientAlert _alert(
    BatteryWarning warning,
    String? alarmTime,
    WallClock wallClock,
  ) {
    final BatteryTranslations$battery$es strings = _strings;
    final String level = BatteryFormat.percent(warning.level);
    final AmbientAlertAction understood = AmbientAlertAction(
      id: BatteryAmbientIds.acknowledge,
      label: strings.understood,
      isPrimary: true,
    );
    final String id = BatteryAmbientIds.alert(warning.kind);
    final int priority = BatteryPriorities.of(warning.kind);
    switch (warning.kind) {
      case BatteryWarningKind.critical:
        return AmbientAlert(
          id: id,
          sourceId: sourceId,
          priority: priority,
          presentation: AmbientAlertPresentation.fullScreen,
          urgency: AmbientUrgency.urgent,
          icon: AppIcons.batteryAlert.iconData,
          title: strings.critical.title(level: level),
          message: BatteryFormat.criticalMessage(
            level: warning.level,
            alarmTime: alarmTime,
          ),
          actions: <AmbientAlertAction>[understood],
          route: BatteryGuardRoutes.critical,
        );
      case BatteryWarningKind.notEnoughForAlarm:
        final DateTime alarmAt = warning.alarmAt!;
        return AmbientAlert(
          id: id,
          sourceId: sourceId,
          priority: priority,
          presentation: AmbientAlertPresentation.banner,
          urgency: AmbientUrgency.warning,
          icon: BatteryLevelIcons.of(warning.level).iconData,
          title: strings.notEnough.title(
            level: level,
            time: BatteryFormat.clock(alarmAt, wallClock),
          ),
          message: strings.notEnough.message,
          actions: <AmbientAlertAction>[understood],
        );
      case BatteryWarningKind.hot:
        return AmbientAlert(
          id: id,
          sourceId: sourceId,
          priority: priority,
          presentation: AmbientAlertPresentation.banner,
          urgency: AmbientUrgency.warning,
          icon: AppIcons.thermometer.iconData,
          title: strings.hot.title(
            temperature: BatteryFormat.celsius(warning.temperatureCelsius ?? 0),
          ),
          message: strings.hot.message,
          actions: <AmbientAlertAction>[understood],
        );
      case BatteryWarningKind.low:
        return AmbientAlert(
          id: id,
          sourceId: sourceId,
          priority: priority,
          presentation: AmbientAlertPresentation.banner,
          urgency: AmbientUrgency.warning,
          quietHours: AmbientQuietHoursPolicy.defer,
          icon: BatteryLevelIcons.of(warning.level).iconData,
          title: strings.low.title(level: level),
          message: alarmTime == null
              ? strings.low.noAlarm
              : strings.low.withAlarm(time: alarmTime),
          actions: <AmbientAlertAction>[understood],
        );
      case BatteryWarningKind.high:
        return AmbientAlert(
          id: id,
          sourceId: sourceId,
          priority: priority,
          presentation: AmbientAlertPresentation.banner,
          quietHours: AmbientQuietHoursPolicy.defer,
          icon: AppIcons.batteryFull.iconData,
          title: strings.high.title(level: level),
          message: strings.high.message,
          actions: <AmbientAlertAction>[
            AmbientAlertAction(
              id: BatteryAmbientIds.acknowledge,
              label: strings.high.done,
              isPrimary: true,
            ),
          ],
        );
    }
  }
}
