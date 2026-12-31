import 'dart:async';

import 'package:core_contracts/core_contracts.dart';
import 'package:core_di/core_di.dart';
import 'package:core_ui/core_ui.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';
import 'package:language_domain/language_domain.dart';
import 'package:settings_contract/settings_contract.dart';

import 'i18n/strings.g.dart' as i18n;
import 'presentation/language_names.dart';
import 'presentation/language_routes.dart';
import 'presentation/language_screen.dart';

/// Plugin del idioma.
///
/// Toma del `ServiceLocator` de la app `LanguagePreferenceRepository`
/// (obligatorio), que registra el adaptador que elige la app
/// (`LanguageSharedPreferences`).
///
/// Al iniciarse pone el idioma guardado, si Alba lo tiene; si no, deja el del
/// sistema. Elegir otro en [LanguageRoutes.base] lo cambia al momento en toda
/// la app y lo guarda. Registra en su scope el resumen de Ajustes
/// (`SettingsSummaryQuery` con el nombre de [LanguageRoutes.base]): el nombre
/// del idioma actual.
class LanguagePlugin extends HomePlugin implements SettingsSummaryQuery {
  LanguagePlugin({required ServiceLocator locator, LocalizationCoordinator? localization, this.exitRoute = '/'})
      : _locator = locator,
        _localization = localization ?? LocalizationCoordinator.instance;

  static const String pluginId = 'language';

  /// Los idiomas que Alba tiene traducidos.
  static const List<String> languages = LocalizationCoordinator.supportedLanguageCodes;

  final ServiceLocator _locator;
  final LocalizationCoordinator _localization;

  /// Adónde se sale si no hay pantalla a la que volver.
  final String exitRoute;

  LanguagePreferenceRepository get _repository => _locator.get<LanguagePreferenceRepository>();

  @override
  String get id => pluginId;

  @override
  String get nameKey => 'language.name';

  @override
  String get descriptionKey => 'language.description';

  @override
  IconData get icon => AppIcons.languages.iconData;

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
        final Object? value = i18n.languageStrings[key];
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
        final String language = PreferredLanguage.resolve(
          saved: await locator.get<LanguagePreferenceRepository>().get(),
          system: _localization.languageCode.value,
          supported: languages,
        );
        if (language != _localization.languageCode.value) {
          _localization.setLanguage(language);
        }
        locator.registerSingleton<SettingsSummaryQuery>(this, instanceName: LanguageRoutes.base);
      },
    );
  }

  /// Cambia el idioma de toda la app y lo guarda.
  Future<void> choose(String languageCode) async {
    _localization.setLanguage(languageCode);
    await _repository.save(languageCode);
  }

  /// El nombre del idioma actual, de nuevo con cada cambio.
  @override
  Stream<SettingsSummary> watchSettingsSummary() {
    final ValueListenable<String> languageCode = _localization.languageCode;
    late final StreamController<SettingsSummary> controller;
    void emit() => controller.add(SettingsSummary(LanguageNames.of(languageCode.value)));
    controller = StreamController<SettingsSummary>(
      onListen: () {
        emit();
        languageCode.addListener(emit);
      },
      onCancel: () {
        languageCode.removeListener(emit);
        unawaited(controller.close());
      },
    );
    return controller.stream;
  }

  @override
  List<RouteBase> get routes => <RouteBase>[
        GoRoute(
          path: LanguageRoutes.base,
          builder: (BuildContext context, GoRouterState state) => ValueListenableBuilder<String>(
            valueListenable: _localization.languageCode,
            builder: (BuildContext context, String selected, Widget? child) => LanguageScreen(
              languages: languages,
              selected: selected,
              onSelected: (String code) => unawaited(choose(code)),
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
