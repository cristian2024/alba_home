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
import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';
import 'package:kitchen_timer_isar/kitchen_timer_isar.dart';
import 'package:plugin_alarm/plugin_alarm.dart';
import 'package:plugin_ambient_sounds/plugin_ambient_sounds.dart';
import 'package:plugin_battery_guard/plugin_battery_guard.dart';
import 'package:plugin_clock/plugin_clock.dart';
import 'package:plugin_kitchen_timer/plugin_kitchen_timer.dart';
import 'package:storage_isar/storage_isar.dart';

import 'navigation/mode_pager.dart';

/// Crea un plugin con las dependencias de la app.
typedef AlbaPluginFactory = HomePlugin Function(ServiceLocator locator, LocalizationCoordinator localization);

/// Adaptadores que elige Alba. Es el único sitio que nombra tecnologías:
/// cambiar Isar, el paquete `alarm`, `just_audio`, shared_preferences o el
/// lector de batería de Android es cambiar esta lista.
List<DependencyModule> albaAdapters() => const <DependencyModule>[
      // Isar exige todos los esquemas al abrir la base: van los de todos los
      // plugins, también los desactivados.
      IsarStorage(features: <IsarFeature>[ClockIsar(), AlarmIsar(), BatteryGuardIsar(), KitchenTimerIsar()]),
      AlarmSchedulerModule(),
      AudioPlaybackModule(),
      BatteryReaderModule(),
      AmbientSoundsSharedPreferences(),
    ];

/// Plugins de Alba, en el orden en que se registran. El primero con pantalla
/// propia es el inicio: el reloj. La batería va después de la alarma, que
/// registra la próxima alarma (`NextAlarmQuery`) al iniciarse.
const List<AlbaPluginFactory> albaPlugins = <AlbaPluginFactory>[
  _clock,
  _alarm,
  _batteryGuard,
  _ambientSounds,
  _kitchenTimer,
];

/// Los modos que se recorren deslizando (09.1): Sonidos a la izquierda del
/// reloj y Cocina a su derecha.
const AlbaModes albaModes = AlbaModes(
  routes: <String>[AmbientSoundsRoutes.base, ClockRoutes.base, KitchenRoutes.base],
  home: ClockRoutes.base,
);

/// Mantener la hora abre ajustes; mientras no existan (fase 5), la lista de
/// alarmas.
HomePlugin _clock(ServiceLocator locator, LocalizationCoordinator localization) => ClockPlugin(
      locator: locator,
      localization: localization,
      settingsRoute: AlarmRoutes.base,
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
