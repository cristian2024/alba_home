import 'dart:async';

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
import 'package:kitchen_timer_isar/kitchen_timer_isar.dart';
import 'package:photo_frame_shared_preferences/photo_frame_shared_preferences.dart';
import 'package:photo_source_local_folder/photo_source_local_folder.dart';
import 'package:plugin_alarm/plugin_alarm.dart';
import 'package:plugin_ambient_sounds/plugin_ambient_sounds.dart';
import 'package:plugin_appliance_mode/plugin_appliance_mode.dart';
import 'package:plugin_battery_guard/plugin_battery_guard.dart';
import 'package:plugin_clock/plugin_clock.dart';
import 'package:plugin_kitchen_timer/plugin_kitchen_timer.dart';
import 'package:plugin_photo_frame/plugin_photo_frame.dart';
import 'package:plugin_settings/plugin_settings.dart';
import 'package:storage_isar/storage_isar.dart';

import 'navigation/mode_pager.dart';

/// Crea un plugin con las dependencias de la app.
typedef AlbaPluginFactory = HomePlugin Function(ServiceLocator locator, LocalizationCoordinator localization);

/// Adaptadores que elige Alba. Es el único sitio que nombra tecnologías:
/// cambiar Isar, el paquete `alarm`, `just_audio`, shared_preferences, el
/// lector de batería de Android, la pantalla o la carpeta de las fotos es
/// cambiar esta lista.
List<DependencyModule> albaAdapters() => const <DependencyModule>[
      // Isar exige todos los esquemas al abrir la base: van los de todos los
      // plugins, también los desactivados.
      IsarStorage(features: <IsarFeature>[ClockIsar(), AlarmIsar(), BatteryGuardIsar(), KitchenTimerIsar()]),
      AlarmSchedulerModule(),
      AudioPlaybackModule(),
      BatteryReaderModule(),
      DisplayControlAndroidModule(),
      AmbientSoundsSharedPreferences(),
      PhotoSourceLocalFolderModule(),
      PhotoFrameSharedPreferences(),
    ];

/// Plugins de Alba, en el orden en que se registran. Las fotos van antes que
/// el reloj, que toma la foto actual (`CurrentPhotoQuery`) al iniciarse, y la
/// batería después de la alarma, que registra la próxima alarma
/// (`NextAlarmQuery`). El modo aparato va primero, para ocultar las barras
/// cuanto antes. El inicio es el reloj ([albaModes]).
const List<AlbaPluginFactory> albaPlugins = <AlbaPluginFactory>[
  _applianceMode,
  _photoFrame,
  _clock,
  _alarm,
  _batteryGuard,
  _ambientSounds,
  _kitchenTimer,
  _settings,
];

/// Los modos que se recorren deslizando (09.1): Sonidos a la izquierda del
/// reloj y Cocina a su derecha.
const AlbaModes albaModes = AlbaModes(
  routes: <String>[AmbientSoundsRoutes.base, ClockRoutes.base, KitchenRoutes.base],
  home: ClockRoutes.base,
);

/// Las secciones de Ajustes que ya tienen pantalla; el resto llega en la
/// fase 5.
const List<SettingsLink> albaSettingsLinks = <SettingsLink>[
  SettingsLink(section: SettingsSection.alarms, route: AlarmRoutes.base),
  SettingsLink(section: SettingsSection.photos, route: PhotoFrameRoutes.base),
];

/// Mantener la hora abre Ajustes.
HomePlugin _clock(ServiceLocator locator, LocalizationCoordinator localization) => ClockPlugin(
      locator: locator,
      localization: localization,
      settingsRoute: SettingsRoutes.base,
      openRoute: openAlbaRoute,
    );

/// Abre la ruta de un bloque del reloj: si es un modo, cambia a su página
/// (`go`); si no, la abre encima (`push`).
void openAlbaRoute(BuildContext context, String route) {
  if (albaModes.routes.contains(route)) {
    context.go(route);
  } else {
    unawaited(context.push(route));
  }
}

HomePlugin _alarm(ServiceLocator locator, LocalizationCoordinator localization) =>
    AlarmPlugin(locator: locator, localization: localization);

HomePlugin _batteryGuard(ServiceLocator locator, LocalizationCoordinator localization) =>
    BatteryGuardPlugin(locator: locator, localization: localization);

HomePlugin _ambientSounds(ServiceLocator locator, LocalizationCoordinator localization) =>
    AmbientSoundsPlugin(locator: locator, localization: localization);

HomePlugin _kitchenTimer(ServiceLocator locator, LocalizationCoordinator localization) =>
    KitchenTimerPlugin(locator: locator, localization: localization);

HomePlugin _applianceMode(ServiceLocator locator, LocalizationCoordinator localization) =>
    ApplianceModePlugin(locator: locator, localization: localization);

HomePlugin _photoFrame(ServiceLocator locator, LocalizationCoordinator localization) =>
    PhotoFramePlugin(locator: locator, localization: localization);

HomePlugin _settings(ServiceLocator locator, LocalizationCoordinator localization) =>
    SettingsPlugin(links: albaSettingsLinks, localization: localization);
