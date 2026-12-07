import 'package:alarm_isar/alarm_isar.dart';
import 'package:alarm_scheduler_alarm/alarm_scheduler_alarm.dart';
import 'package:audio_playback_just_audio/audio_playback_just_audio.dart';
import 'package:battery_guard_isar/battery_guard_isar.dart';
import 'package:battery_reader_android/battery_reader_android.dart';
import 'package:clock_isar/clock_isar.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:core_di/core_di.dart';
import 'package:core_ui/core_ui.dart';
import 'package:plugin_alarm/plugin_alarm.dart';
import 'package:plugin_battery_guard/plugin_battery_guard.dart';
import 'package:plugin_clock/plugin_clock.dart';
import 'package:storage_isar/storage_isar.dart';

/// Crea un plugin con las dependencias de la app.
typedef AlbaPluginFactory = HomePlugin Function(ServiceLocator locator, LocalizationCoordinator localization);

/// Adaptadores que elige Alba. Es el único sitio que nombra tecnologías:
/// cambiar Isar, el paquete `alarm`, `just_audio` o el lector de batería de
/// Android es cambiar esta lista.
List<DependencyModule> albaAdapters() => const <DependencyModule>[
      // Isar exige todos los esquemas al abrir la base: van los de todos los
      // plugins, también los desactivados.
      IsarStorage(features: <IsarFeature>[ClockIsar(), AlarmIsar(), BatteryGuardIsar()]),
      AlarmSchedulerModule(),
      AudioPlaybackModule(),
      BatteryReaderModule(),
    ];

/// Plugins de Alba, en el orden en que se registran. El primero con pantalla
/// propia es el inicio: el reloj. La batería va después de la alarma, que
/// registra la próxima alarma (`NextAlarmQuery`) al iniciarse.
const List<AlbaPluginFactory> albaPlugins = <AlbaPluginFactory>[_clock, _alarm, _batteryGuard];

/// Mantener la hora abre ajustes; mientras no existan (fase 5), la lista de
/// alarmas.
HomePlugin _clock(ServiceLocator locator, LocalizationCoordinator localization) =>
    ClockPlugin(locator: locator, localization: localization, settingsRoute: AlarmRoutes.base);

HomePlugin _alarm(ServiceLocator locator, LocalizationCoordinator localization) =>
    AlarmPlugin(locator: locator, localization: localization);

HomePlugin _batteryGuard(ServiceLocator locator, LocalizationCoordinator localization) =>
    BatteryGuardPlugin(locator: locator, localization: localization);
