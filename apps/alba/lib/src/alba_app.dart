import 'dart:async';

import 'package:clock_contract/clock_contract.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:core_ui/core_ui.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'alba_bootstrap.dart';
import 'alba_composition.dart';
import 'ambient/ambient_alert_navigator.dart';
import 'ambient/ambient_host.dart';
import 'navigation/idle_return.dart';
import 'navigation/language_routes.dart';
import 'navigation/mode_pager.dart';

/// Raíz de la app: tema (de noche, negro y ámbar en todas las pantallas),
/// idioma, rutas de los plugins listos, avisos a pantalla completa, el paso
/// entre modos deslizando y la vuelta al reloj tras un minuto sin tocar.
///
/// El inicio (`/`) lleva a la pantalla del primer plugin con entrada propia:
/// el reloj.
class AlbaApp extends StatefulWidget {
  const AlbaApp({super.key, required this.environment, this.modes = albaModes});

  final AlbaEnvironment environment;

  /// Los modos que se recorren deslizando.
  final AlbaModes modes;

  /// Nombre de la app en el sistema (no se traduce).
  static const String appName = 'Alba';

  static const String home = '/';

  @override
  State<AlbaApp> createState() => _AlbaAppState();
}

class _AlbaAppState extends State<AlbaApp> {
  List<HomePlugin> get _plugins => widget.environment.plugins;

  AmbientHost get _ambient => widget.environment.ambient;

  late final List<String> _entries = <String>[
    for (final HomePlugin plugin in _plugins)
      if (plugin is HomePluginEntryRoute)
        (plugin as HomePluginEntryRoute).entryRoute,
  ];

  /// El inicio: el de los modos si su plugin arrancó o, si no, el primero con
  /// pantalla propia.
  late final String? _entry = _entries.contains(widget.modes.home)
      ? widget.modes.home
      : _entries.firstOrNull;

  /// Solo los modos cuyo plugin arrancó.
  late final AlbaModes _modes = widget.modes.onlyAvailable(_entries.toSet());

  late final GoRouter _router = GoRouter(
    initialLocation: AlbaApp.home,
    redirect: (BuildContext context, GoRouterState state) =>
        state.matchedLocation == AlbaApp.home ? _entry : null,
    routes: <RouteBase>[
      GoRoute(
        path: AlbaApp.home,
        builder: (BuildContext context, GoRouterState state) =>
            const SizedBox.shrink(),
      ),
      ...withModePager(
        withLanguageRebuild(<RouteBase>[
          for (final HomePlugin plugin in _plugins) ...plugin.routes,
        ]),
        _modes,
      ),
    ],
  );

  /// Si hay un aviso a pantalla completa: mientras lo haya, no se vuelve al
  /// reloj por no tocar la pantalla.
  late final Stream<bool> _fullScreenAlert = _ambient.watch().map(
    (AmbientResolution resolution) => resolution.fullScreen != null,
  );

  StreamSubscription<NightPhase>? _phase;
  bool _night = false;

  @override
  void initState() {
    super.initState();
    _phase = widget.environment.nightMode?.watchPhase().listen((
      NightPhase phase,
    ) {
      if (phase.isNight != _night) {
        setState(() => _night = phase.isNight);
      }
    });
  }

  @override
  void dispose() {
    unawaited(_phase?.cancel());
    _router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ValueListenable<String> languageCode =
        widget.environment.localization.languageCode;
    return LanguageScope(
      languageCode: languageCode,
      child: ValueListenableBuilder<String>(
        valueListenable: languageCode,
        builder: (BuildContext context, String language, Widget? child) =>
            AppToneScope(
              tone: _night ? AppTone.night : AppTone.surface,
              child: MaterialApp.router(
                title: AlbaApp.appName,
                debugShowCheckedModeBanner: false,
                theme: _night ? AppTheme.night : AppTheme.light,
                darkTheme: _night ? AppTheme.night : AppTheme.dark,
                locale: Locale(language),
                localizationsDelegates:
                    LocalizationCoordinator.localizationsDelegates,
                supportedLocales: LocalizationCoordinator.supportedLocales,
                routerConfig: _router,
                // Ajusta todo al espacio útil de la pantalla (diálogos
                // incluidos).
                builder: (BuildContext context, Widget? child) => AppViewport(
                  child: IdleReturn(
                    isHome: () => _router.state.matchedLocation == _entry,
                    onReturn: () => _router.go(AlbaApp.home),
                    blocked: _fullScreenAlert,
                    child: AmbientAlertNavigator(
                      host: _ambient,
                      router: _router,
                      child: child ?? const SizedBox.shrink(),
                    ),
                  ),
                ),
              ),
            ),
      ),
    );
  }
}
