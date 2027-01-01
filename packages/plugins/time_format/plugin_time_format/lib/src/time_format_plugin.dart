import 'dart:async';

import 'package:core_contracts/core_contracts.dart';
import 'package:core_di/core_di.dart';
import 'package:core_ui/core_ui.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';
import 'package:settings_contract/settings_contract.dart';
import 'package:time_format/time_format.dart';
import 'package:time_format_domain/time_format_domain.dart';

import 'i18n/strings.g.dart' as i18n;
import 'presentation/time_format_routes.dart';
import 'presentation/time_format_screen.dart';

/// Plugin del formato de hora.
///
/// Toma del `ServiceLocator` de la app `TimeFormatRepository` (obligatorio),
/// que registra el adaptador que elige la app (`TimeFormatSharedPreferences`).
///
/// Al iniciarse pone el formato guardado (24 horas si aún no hay ninguno) en
/// [TimeFormatCoordinator], de donde lo leen los demás plugins, con los textos
/// de «a. m.» y «p. m.» del idioma actual. Elegir otro en
/// [TimeFormatRoutes.base] lo cambia al momento y lo guarda. Registra en su
/// scope el resumen de Ajustes (`SettingsSummaryQuery` con el nombre de
/// [TimeFormatRoutes.base]).
class TimeFormatPlugin extends HomePlugin implements SettingsSummaryQuery {
  TimeFormatPlugin({
    required ServiceLocator locator,
    LocalizationCoordinator? localization,
    TimeFormatCoordinator? timeFormat,
    this.exitRoute = '/',
  }) : _locator = locator,
       _localization = localization ?? LocalizationCoordinator.instance,
       _timeFormat = timeFormat ?? TimeFormatCoordinator.instance;

  static const String pluginId = 'time_format';

  final ServiceLocator _locator;
  final LocalizationCoordinator _localization;
  final TimeFormatCoordinator _timeFormat;

  /// Adónde se sale si no hay pantalla a la que volver.
  final String exitRoute;

  TimeFormat get _format => _timeFormat.formatter.format;

  @override
  String get id => pluginId;

  @override
  String get nameKey => 'timeFormat.name';

  @override
  String get descriptionKey => 'timeFormat.description';

  @override
  IconData get icon => AppIcons.clock.iconData;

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
        final Object? value = i18n.timeFormatStrings[key];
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
        _apply(
          await locator.get<TimeFormatRepository>().get() ?? TimeFormat.hours24,
        );
        _localization.languageCode.addListener(_onLanguageChanged);
        locator.registerSingleton<SettingsSummaryQuery>(
          this,
          instanceName: TimeFormatRoutes.base,
        );
      },
    );
  }

  void _apply(TimeFormat format) {
    final i18n.TimeFormatTranslations$timeFormat$es strings =
        i18n.timeFormatStrings.timeFormat;
    _timeFormat.formatter = TimeFormatter(
      format: format,
      am: strings.am,
      pm: strings.pm,
    );
  }

  /// «a. m.» pasa a «AM».
  void _onLanguageChanged() => _apply(_format);

  /// Cambia el formato de toda la app y lo guarda.
  Future<void> choose(TimeFormat format) async {
    _apply(format);
    await _locator.get<TimeFormatRepository>().save(format);
  }

  static SettingsSummary _summaryOf(TimeFormat format) {
    final i18n.TimeFormatTranslations$timeFormat$es strings =
        i18n.timeFormatStrings.timeFormat;
    return SettingsSummary(switch (format) {
      TimeFormat.hours24 => strings.hours24,
      TimeFormat.hours12 => strings.hours12,
    });
  }

  /// El formato actual, de nuevo con cada cambio (también de idioma).
  @override
  Stream<SettingsSummary> watchSettingsSummary() {
    StreamSubscription<TimeFormatter>? subscription;
    late final StreamController<SettingsSummary> controller;
    controller = StreamController<SettingsSummary>(
      onListen: () {
        controller.add(_summaryOf(_format));
        subscription = _timeFormat.changes.listen(
          (TimeFormatter formatter) =>
              controller.add(_summaryOf(formatter.format)),
        );
      },
      onCancel: () {
        unawaited(subscription?.cancel());
        unawaited(controller.close());
      },
    );
    return controller.stream;
  }

  @override
  List<RouteBase> get routes => <RouteBase>[
    GoRoute(
      path: TimeFormatRoutes.base,
      builder: (BuildContext context, GoRouterState state) =>
          StreamBuilder<TimeFormatter>(
            stream: _timeFormat.changes,
            builder:
                (BuildContext context, AsyncSnapshot<TimeFormatter> snapshot) =>
                    TimeFormatScreen(
                      selected: _format,
                      onSelected: (TimeFormat format) =>
                          unawaited(choose(format)),
                      onBack: () => context.canPop()
                          ? context.pop()
                          : context.go(exitRoute),
                    ),
          ),
    ),
  ];

  @override
  Future<void> dispose() async {
    _localization.languageCode.removeListener(_onLanguageChanged);
    if (_locator.hasScope(pluginId)) {
      await _locator.dropScope(pluginId);
    }
  }
}
