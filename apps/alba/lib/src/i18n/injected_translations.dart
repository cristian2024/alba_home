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

/// Paquetes cuyos textos inyecta la app, con el nombre con que se registran
/// en `LocalizationCoordinator`. La app define todos sus textos en
/// `assets/i18n/<paquete>/<idioma>.json`: es lo que se ve en pantalla y el
/// único sitio que se edita. Los JSON de cada paquete solo son su contrato de
/// claves y el respaldo.
const List<String> injectedTranslationPackages = <String>[
  'core_ui',
  AgendaPlugin.pluginId,
  AlarmPlugin.pluginId,
  AmbientSoundsPlugin.pluginId,
  ApplianceModePlugin.pluginId,
  BatteryGuardPlugin.pluginId,
  ClockPlugin.pluginId,
  HuaweiGuidePlugin.pluginId,
  KitchenTimerPlugin.pluginId,
  LanguagePlugin.pluginId,
  PhotoFramePlugin.pluginId,
  SettingsPlugin.pluginId,
  TimeFormatPlugin.pluginId,
];
