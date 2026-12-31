import 'dart:async';

import 'package:core_contracts/core_contracts.dart';
import 'package:core_di/core_di.dart';
import 'package:core_ui/core_ui.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';
import 'package:huawei_guide_domain/huawei_guide_domain.dart';
import 'package:settings_contract/settings_contract.dart';

import 'i18n/strings.g.dart' as i18n;
import 'presentation/huawei_guide_routes.dart';
import 'presentation/huawei_guide_screen.dart';

/// Plugin de la guía de Huawei.
///
/// Toma del `ServiceLocator` de la app `HuaweiGuideRepository` y
/// `AppLaunchSettings` (obligatorios), que registran los adaptadores que
/// elige la app (`HuaweiGuideSharedPreferences` y `HuaweiGuideAndroidModule`).
///
/// Registra en su scope el resumen de Ajustes (`SettingsSummaryQuery` con el
/// nombre de [HuaweiGuideRoutes.base]): «Pendiente · recomendado», que
/// resalta la fila, hasta que el usuario pulsa «Ya lo hice».
class HuaweiGuidePlugin extends HomePlugin implements SettingsSummaryQuery {
  HuaweiGuidePlugin({required ServiceLocator locator, LocalizationCoordinator? localization, this.exitRoute = '/'})
      : _locator = locator,
        _localization = localization ?? LocalizationCoordinator.instance;

  static const String pluginId = 'huawei_guide';

  final ServiceLocator _locator;
  final LocalizationCoordinator _localization;

  /// Adónde se sale si no hay pantalla a la que volver.
  final String exitRoute;

  final ValueNotifier<bool> _done = ValueNotifier<bool>(false);

  /// Si el usuario ya completó la guía.
  ValueListenable<bool> get done => _done;

  @override
  String get id => pluginId;

  @override
  String get nameKey => 'huawei.name';

  @override
  String get descriptionKey => 'huawei.description';

  @override
  IconData get icon => AppIcons.shieldAlert.iconData;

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
        final Object? value = i18n.huaweiGuideStrings[key];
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
    await _locator.pushScope(
      pluginId,
      init: (ServiceLocator locator) async {
        _done.value = await locator.get<HuaweiGuideRepository>().isDone();
        locator.registerSingleton<SettingsSummaryQuery>(this, instanceName: HuaweiGuideRoutes.base);
      },
    );
  }

  /// Marca la guía como hecha o pendiente y lo guarda.
  Future<void> setDone(bool done) async {
    _done.value = done;
    await _locator.get<HuaweiGuideRepository>().setDone(done);
  }

  /// «Pendiente · recomendado» (resaltado) o «Hecho», de nuevo con cada
  /// cambio.
  @override
  Stream<SettingsSummary> watchSettingsSummary() {
    late final StreamController<SettingsSummary> controller;
    void emit() {
      final i18n.HuaweiGuideTranslations$huawei$summary$es summary = i18n.huaweiGuideStrings.huawei.summary;
      controller.add(_done.value ? SettingsSummary(summary.done) : SettingsSummary(summary.pending, attention: true));
    }

    controller = StreamController<SettingsSummary>(
      onListen: () {
        emit();
        _done.addListener(emit);
      },
      onCancel: () {
        _done.removeListener(emit);
        unawaited(controller.close());
      },
    );
    return controller.stream;
  }

  @override
  List<RouteBase> get routes => <RouteBase>[
        GoRoute(
          path: HuaweiGuideRoutes.base,
          builder: (BuildContext context, GoRouterState state) => ValueListenableBuilder<bool>(
            valueListenable: _done,
            builder: (BuildContext context, bool done, Widget? child) => HuaweiGuideScreen(
              done: done,
              onOpenSettings: _locator.get<AppLaunchSettings>().open,
              onDoneChanged: (bool value) => unawaited(setDone(value)),
              onBack: () => context.canPop() ? context.pop() : context.go(exitRoute),
            ),
          ),
        ),
      ];

  @override
  Future<void> dispose() async {
    if (_locator.hasScope(pluginId)) {
      await _locator.dropScope(pluginId);
    }
  }
}
