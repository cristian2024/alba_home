import 'dart:async';

import 'package:agenda_isar/agenda_isar.dart';
import 'package:alarm_isar/alarm_isar.dart';
import 'package:alarm_scheduler_alarm/alarm_scheduler_alarm.dart';
import 'package:ambient_sounds_shared_preferences/ambient_sounds_shared_preferences.dart';
import 'package:audio_playback_just_audio/audio_playback_just_audio.dart';
import 'package:battery_guard_isar/battery_guard_isar.dart';
import 'package:battery_reader_android/battery_reader_android.dart';
import 'package:clock_isar/clock_isar.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:core_di/core_di.dart';
import 'package:core_ui/core_ui.dart';
import 'package:display_control_android/display_control_android.dart';
import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';
import 'package:huawei_guide_android/huawei_guide_android.dart';
import 'package:huawei_guide_shared_preferences/huawei_guide_shared_preferences.dart';
import 'package:kitchen_timer_isar/kitchen_timer_isar.dart';
import 'package:language_shared_preferences/language_shared_preferences.dart';
import 'package:photo_frame_shared_preferences/photo_frame_shared_preferences.dart';
import 'package:photo_source_local_folder/photo_source_local_folder.dart';
import 'package:plugin_agenda/plugin_agenda.dart';
import 'package:plugin_alarm/plugin_alarm.dart';
import 'package:plugin_ambient_sounds/plugin_ambient_sounds.dart';
import 'package:plugin_appliance_mode/plugin_appliance_mode.dart';
import 'package:plugin_battery_guard/plugin_battery_guard.dart';
import 'package:plugin_clock/plugin_clock.dart';
import 'package:plugin_huawei_guide/plugin_huawei_guide.dart';
import 'package:plugin_kitchen_timer/plugin_kitchen_timer.dart';
import 'package:plugin_language/plugin_language.dart';
import 'package:plugin_photo_frame/plugin_photo_frame.dart';
import 'package:plugin_settings/plugin_settings.dart';
import 'package:plugin_time_format/plugin_time_format.dart';
import 'package:storage_isar/storage_isar.dart';
import 'package:time_format_shared_preferences/time_format_shared_preferences.dart';

import 'ambient/ambient_host.dart';
import 'navigation/mode_pager.dart';

/// Crea un plugin con las dependencias de la app.
typedef AlbaPluginFactory =
    HomePlugin Function(
      ServiceLocator locator,
      LocalizationCoordinator localization,
    );

/// Adaptadores que elige Alba. Es el único sitio que nombra tecnologías:
/// cambiar Isar, el paquete `alarm`, `just_audio`, shared_preferences, el
/// lector de batería de Android, la pantalla, la carpeta de las fotos o los
/// ajustes de EMUI es cambiar esta lista.
List<DependencyModule> albaAdapters() => const <DependencyModule>[
  // Isar exige todos los esquemas al abrir la base: van los de todos los
  // plugins, también los desactivados.
  IsarStorage(
    features: <IsarFeature>[
      ClockIsar(),
      AlarmIsar(),
      BatteryGuardIsar(),
      KitchenTimerIsar(),
      AgendaIsar(),
    ],
  ),
  AlarmSchedulerModule(),
  AudioPlaybackModule(),
  BatteryReaderModule(),
  DisplayControlAndroidModule(),
  AmbientSoundsSharedPreferences(),
  PhotoSourceLocalFolderModule(),
  PhotoFrameSharedPreferences(),
  LanguageSharedPreferences(),
  TimeFormatSharedPreferences(),
  HuaweiGuideSharedPreferences(),
  HuaweiGuideAndroidModule(),
];

/// Plugins de Alba, en el orden en que se registran. Las fotos van antes que
/// el reloj, que toma la foto actual (`CurrentPhotoQuery`) al iniciarse, y la
/// batería después de la alarma, que registra la próxima alarma
/// (`NextAlarmQuery`). La agenda va después del reloj, que registra el horario
/// de noche (`NightHoursQuery`). El modo aparato va primero, para ocultar las
/// barras cuanto antes, y el idioma y el formato de hora después, para poner los
/// elegidos antes de que el resto pinte nada. El inicio es el reloj ([albaModes]).
const List<AlbaPluginFactory> albaPlugins = <AlbaPluginFactory>[
  _applianceMode,
  _language,
  _timeFormat,
  _photoFrame,
  _clock,
  _alarm,
  _batteryGuard,
  _ambientSounds,
  _kitchenTimer,
  _agenda,
  _huaweiGuide,
  _settings,
];

/// Los modos que se recorren deslizando (09.1): Sonidos a la izquierda del
/// reloj, y Cocina y Agenda a su derecha.
const AlbaModes albaModes = AlbaModes(
  routes: <String>[
    AmbientSoundsRoutes.base,
    ClockRoutes.base,
    KitchenRoutes.base,
    AgendaRoutes.base,
  ],
  home: ClockRoutes.base,
);

/// Las secciones de Ajustes (08.1) y la pantalla de cada una, que es de su
/// plugin. Cada plugin publica el resumen de su fila con el nombre de esa
/// ruta.
const List<SettingsLink> albaSettingsLinks = <SettingsLink>[
  SettingsLink(section: SettingsSection.huawei, route: HuaweiGuideRoutes.base),
  SettingsLink(section: SettingsSection.alarms, route: AlarmRoutes.base),
  SettingsLink(section: SettingsSection.agenda, route: AgendaRoutes.base),
  SettingsLink(
    section: SettingsSection.night,
    route: ClockRoutes.nightSchedule,
  ),
  SettingsLink(
    section: SettingsSection.battery,
    route: BatteryGuardRoutes.settings,
  ),
  SettingsLink(section: SettingsSection.photos, route: PhotoFrameRoutes.base),
  SettingsLink(section: SettingsSection.language, route: LanguageRoutes.base),
  SettingsLink(
    section: SettingsSection.timeFormat,
    route: TimeFormatRoutes.base,
  ),
];

/// Mantener la hora abre Ajustes. Lo pendiente de la agenda va delante de la
/// alarma (10.12b).
HomePlugin _clock(
  ServiceLocator locator,
  LocalizationCoordinator localization,
) => ClockPlugin(
  locator: locator,
  localization: localization,
  settingsRoute: SettingsRoutes.base,
  openRoute: openAlbaRoute,
  byPrioritySources: const <String>{AgendaPlugin.pluginId},
);

/// Abre la ruta de un bloque del reloj o de una sección de Ajustes: si es un
/// modo, cambia a su página (`go`); si no, la abre encima (`push`).
void openAlbaRoute(BuildContext context, String route) {
  if (albaModes.routes.contains(route)) {
    context.go(route);
  } else {
    unawaited(context.push(route));
  }
}

HomePlugin _alarm(
  ServiceLocator locator,
  LocalizationCoordinator localization,
) => AlarmPlugin(locator: locator, localization: localization);

HomePlugin _batteryGuard(
  ServiceLocator locator,
  LocalizationCoordinator localization,
) => BatteryGuardPlugin(locator: locator, localization: localization);

HomePlugin _ambientSounds(
  ServiceLocator locator,
  LocalizationCoordinator localization,
) => AmbientSoundsPlugin(locator: locator, localization: localization);

HomePlugin _kitchenTimer(
  ServiceLocator locator,
  LocalizationCoordinator localization,
) => KitchenTimerPlugin(locator: locator, localization: localization);

/// Sus avisos esperan callados mientras haya otro más importante a pantalla
/// completa, como la batería crítica.
HomePlugin _agenda(
  ServiceLocator locator,
  LocalizationCoordinator localization,
) => AgendaPlugin(
  locator: locator,
  localization: localization,
  holdAlerts: locator.isRegistered<AmbientHost>()
      ? locator.get<AmbientHost>().watchFullScreenAbove(
          AgendaPlugin.alertPriority,
        )
      : null,
);

HomePlugin _applianceMode(
  ServiceLocator locator,
  LocalizationCoordinator localization,
) => ApplianceModePlugin(locator: locator, localization: localization);

HomePlugin _photoFrame(
  ServiceLocator locator,
  LocalizationCoordinator localization,
) => PhotoFramePlugin(locator: locator, localization: localization);

HomePlugin _language(
  ServiceLocator locator,
  LocalizationCoordinator localization,
) => LanguagePlugin(locator: locator, localization: localization);

HomePlugin _timeFormat(
  ServiceLocator locator,
  LocalizationCoordinator localization,
) => TimeFormatPlugin(locator: locator, localization: localization);

HomePlugin _huaweiGuide(
  ServiceLocator locator,
  LocalizationCoordinator localization,
) => HuaweiGuidePlugin(locator: locator, localization: localization);

HomePlugin _settings(
  ServiceLocator locator,
  LocalizationCoordinator localization,
) => SettingsPlugin(
  links: albaSettingsLinks,
  locator: locator,
  localization: localization,
  openRoute: openAlbaRoute,
);
