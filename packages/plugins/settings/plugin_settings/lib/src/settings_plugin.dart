import 'dart:async';

import 'package:core_contracts/core_contracts.dart';
import 'package:core_di/core_di.dart';
import 'package:core_ui/core_ui.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';
import 'package:settings_contract/settings_contract.dart';

import 'i18n/strings.g.dart' as i18n;
import 'presentation/settings_routes.dart';
import 'presentation/settings_screen.dart';
import 'settings_link.dart';

/// Cómo abre la app la ruta de una sección.
typedef SettingsRouteOpener = void Function(BuildContext context, String route);

/// Plugin de los ajustes: el índice de 08.1. La app le da las secciones
/// ([links]) con la ruta de la pantalla de cada una; el reloj lo abre al
/// mantener la hora.
///
/// Bajo el título, cada fila lleva el resumen de su sección («2 activas ·
/// próxima a las 6:30») si el plugin dueño registró en [locator] una
/// `SettingsSummaryQuery` con el nombre de la ruta de la fila.
///
/// Tocar una fila abre su ruta con `push`, salvo que la app pase `openRoute`
/// (p. ej. para cambiar de modo con `go`).
class SettingsPlugin extends HomePlugin implements HomePluginEntryRoute {
  SettingsPlugin({
    required this.links,
    ServiceLocator? locator,
    LocalizationCoordinator? localization,
    SettingsRouteOpener? openRoute,
    this.exitRoute = '/',
  }) : _locator = locator,
       _openRoute = openRoute,
       _localization = localization ?? LocalizationCoordinator.instance;

  static const String pluginId = 'settings';

  final List<SettingsLink> links;

  /// Adónde se sale al cerrar si no hay pantalla a la que volver.
  final String exitRoute;
  final ServiceLocator? _locator;
  final SettingsRouteOpener? _openRoute;
  final LocalizationCoordinator _localization;

  @override
  String get id => pluginId;

  @override
  String get nameKey => 'settings.name';

  @override
  String get descriptionKey => 'settings.description';

  @override
  IconData get icon => AppIcons.settings.iconData;

  @override
  String get version => '0.2.2';

  @override
  String get entryRoute => SettingsRoutes.base;

  @override
  Future<bool> isAvailable() async => true;

  /// Registra el idioma y las traducciones del plugin. Es idempotente.
  void registerLocalization() {
    _localization.register(
      pluginId,
      (String code) => i18n.LocaleSettings.setLocaleRawSync(code),
      translate: (String key) {
        final Object? value = i18n.settingsStrings[key];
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
  Future<void> initialize() async => registerLocalization();

  @override
  List<RouteBase> get routes => <RouteBase>[
    GoRoute(
      path: SettingsRoutes.base,
      builder: (BuildContext context, GoRouterState state) => SettingsScreen(
        links: links,
        summaryFor: _summaryFor,
        onOpen: (String route) => _open(context, route),
        onClose: () => context.canPop() ? context.pop() : context.go(exitRoute),
      ),
    ),
  ];

  void _open(BuildContext context, String route) {
    final SettingsRouteOpener? open = _openRoute;
    if (open == null) {
      unawaited(context.push(route));
    } else {
      open(context, route);
    }
  }

  /// El resumen de la sección de [route], si su plugin lo publica.
  SettingsSummaryQuery? _summaryFor(String route) {
    final ServiceLocator? locator = _locator;
    return locator != null &&
            locator.isRegistered<SettingsSummaryQuery>(instanceName: route)
        ? locator.get<SettingsSummaryQuery>(instanceName: route)
        : null;
  }

  @override
  Future<void> dispose() async {}
}
