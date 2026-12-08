import 'package:core_battery/core_battery.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:core_di/core_di.dart';
import 'package:core_display/core_display.dart';
import 'package:core_ui/core_ui.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

import 'domain/appliance_mode_service.dart';
import 'i18n/strings.g.dart' as i18n;

/// Plugin del modo aparato. No tiene pantallas: al iniciarse oculta las
/// barras del sistema y mantiene la pantalla encendida mientras el teléfono
/// está enchufado; al liberarse lo deshace.
///
/// Toma del `ServiceLocator` de la app `DisplayControl` (obligatorio) y
/// `BatteryReader` (opcional: sin él, la pantalla siempre queda encendida).
class ApplianceModePlugin extends HomePlugin {
  ApplianceModePlugin({required ServiceLocator locator, LocalizationCoordinator? localization})
      : _locator = locator,
        _localization = localization ?? LocalizationCoordinator.instance;

  static const String pluginId = 'appliance_mode';

  final ServiceLocator _locator;
  final LocalizationCoordinator _localization;
  ApplianceModeService? _service;

  /// El servicio en marcha; `null` antes de [initialize] y tras [dispose].
  ApplianceModeService? get service => _service;

  @override
  String get id => pluginId;

  @override
  String get nameKey => 'appliance.name';

  @override
  String get descriptionKey => 'appliance.description';

  @override
  IconData get icon => AppIcons.plug.iconData;

  @override
  String get version => '0.1.0';

  @override
  Future<bool> isAvailable() async => true;

  /// Registra el idioma y las traducciones del plugin. Es idempotente.
  void registerLocalization() {
    _localization.register(
      pluginId,
      (String code) => i18n.LocaleSettings.setLocaleRawSync(code),
      translate: (String key) {
        final Object? value = i18n.applianceStrings[key];
        return value is String ? value : null;
      },
      override: (String code, Map<String, Object?> overrides) =>
          i18n.LocaleSettings.instance.overrideTranslationsFromMapSync(
            locale: i18n.AppLocaleUtils.parse(code),
            isFlatMap: false,
            map: overrides,
          ),
    );
  }

  @override
  Future<void> initialize() async {
    registerLocalization();
    final ApplianceModeService service = ApplianceModeService(
      display: _locator.get<DisplayControl>(),
      battery: _locator.isRegistered<BatteryReader>() ? _locator.get<BatteryReader>() : null,
    );
    await service.start();
    _service = service;
  }

  @override
  List<RouteBase> get routes => const <RouteBase>[];

  @override
  Future<void> dispose() async {
    final ApplianceModeService? service = _service;
    _service = null;
    await service?.stop();
  }
}
