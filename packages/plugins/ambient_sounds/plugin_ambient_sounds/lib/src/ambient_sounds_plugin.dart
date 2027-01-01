import 'dart:async';

import 'package:ambient_sounds_domain/ambient_sounds_domain.dart';
import 'package:core_audio/core_audio.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:core_di/core_di.dart';
import 'package:core_events/core_events.dart';
import 'package:core_ui/core_ui.dart';
import 'package:core_utils/core_utils.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:time_format/time_format.dart';
import 'package:wall_clock/wall_clock.dart';

import 'ambient_sounds_dependencies.dart';
import 'domain/ambient_sounds_service.dart';
import 'i18n/strings.g.dart' as i18n;
import 'presentation/ambient_sounds_routes.dart';
import 'presentation/common/ambient_sounds_cubit.dart';
import 'presentation/common/sounds_ambient.dart';
import 'presentation/sounds/sounds_screen.dart';
import 'presentation/timer/sleep_timer_screen.dart';

/// Plugin de los sonidos para dormir.
///
/// Toma del `ServiceLocator` de la app:
/// - `AudioPlayback` y `SoundPreferencesRepository` (obligatorios), que
///   registran los adaptadores que elige la app.
/// - `EventBus` (opcional): con él, el sonido se para cuando suena una
///   alarma.
/// - `Clock` y `WallClock` (opcionales: si faltan usa los suyos).
///
/// Para el reloj es [AmbientStatusSource]: mientras suena, el bloque con lo
/// que falta para el apagado (04.4n).
class AmbientSoundsPlugin extends HomePlugin
    implements HomePluginEntryRoute, AmbientStatusSource {
  AmbientSoundsPlugin({
    required ServiceLocator locator,
    LocalizationCoordinator? localization,
    Duration? tickEvery = const Duration(seconds: 5),
  }) : _locator = locator,
       _localization = localization ?? LocalizationCoordinator.instance,
       _tickEvery = tickEvery;

  static const String pluginId = 'ambient_sounds';

  final ServiceLocator _locator;
  final LocalizationCoordinator _localization;

  /// Cada cuánto comprueba el apagado y pone al día lo que falta; `null`,
  /// nunca (los tests lo hacen a mano).
  final Duration? _tickEvery;
  final StreamController<void> _languageChanges =
      StreamController<void>.broadcast();
  StreamSubscription<TimeFormatter>? _timeFormatSubscription;
  Timer? _tickTimer;

  AmbientSoundsDependencies get _dependencies =>
      _locator.get<AmbientSoundsDependencies>();

  @override
  String get id => pluginId;

  @override
  String get nameKey => 'sounds.name';

  @override
  String get descriptionKey => 'sounds.description';

  @override
  IconData get icon => AppIcons.waves.iconData;

  @override
  String get version => '0.1.2';

  @override
  String get entryRoute => AmbientSoundsRoutes.base;

  @override
  Future<bool> isAvailable() async => true;

  /// Registra el idioma y las traducciones del plugin. Es idempotente.
  void registerLocalization() {
    _localization.register(
      pluginId,
      (String code) => i18n.LocaleSettings.setLocaleRawSync(code),
      translate: (String key) {
        final Object? value = i18n.soundsStrings[key];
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
        final AmbientSoundsService service = AmbientSoundsService(
          playback: locator.get<AudioPlayback>(),
          repository: locator.get<SoundPreferencesRepository>(),
          clock: locator.isRegistered<Clock>()
              ? locator.get<Clock>()
              : const SystemClock(),
          events: locator.isRegistered<EventBus>()
              ? locator.get<EventBus>()
              : null,
        );
        await service.start();
        locator.registerSingleton<AmbientSoundsDependencies>(
          AmbientSoundsDependencies(
            service: service,
            wallClock: locator.isRegistered<WallClock>()
                ? locator.get<WallClock>()
                : const SystemWallClock(),
          ),
          dispose: (AmbientSoundsDependencies dependencies) =>
              dependencies.service.dispose(),
        );
        _localization.languageCode.addListener(_onLanguageChanged);
        _timeFormatSubscription = TimeFormatCoordinator.instance.changes.listen(
          (TimeFormatter formatter) => _onLanguageChanged(),
        );
        final Duration? every = _tickEvery;
        if (every != null) {
          _tickTimer = Timer.periodic(
            every,
            (Timer timer) => unawaited(service.tick()),
          );
        }
      },
    );
  }

  void _onLanguageChanged() {
    if (!_languageChanges.isClosed) {
      _languageChanges.add(null);
    }
  }

  @override
  Stream<List<AmbientStatus>> watchStatuses() {
    final AmbientSoundsService service = _dependencies.service;
    final WallClock wallClock = _dependencies.wallClock;
    final List<StreamSubscription<Object?>> subscriptions =
        <StreamSubscription<Object?>>[];
    late final StreamController<List<AmbientStatus>> controller;
    void add(AmbientSoundsSnapshot snapshot) =>
        controller.add(SoundsAmbient.statuses(snapshot, wallClock));
    controller = StreamController<List<AmbientStatus>>(
      onListen: () {
        add(service.current);
        subscriptions
          ..add(service.changes.listen(add))
          ..add(
            _languageChanges.stream.listen((void _) => add(service.current)),
          );
      },
      onCancel: () {
        for (final StreamSubscription<Object?> subscription in subscriptions) {
          unawaited(subscription.cancel());
        }
        unawaited(controller.close());
      },
    );
    return controller.stream;
  }

  @override
  List<RouteBase> get routes => <RouteBase>[
    GoRoute(
      path: AmbientSoundsRoutes.base,
      builder: (BuildContext context, GoRouterState state) =>
          BlocProvider<AmbientSoundsCubit>(
            create: (BuildContext context) =>
                AmbientSoundsCubit(_dependencies.service),
            child: SoundsScreen(
              catalog: _dependencies.service.catalog,
              wallClock: _dependencies.wallClock,
              onOpenTimer: () => context.push(AmbientSoundsRoutes.timer),
            ),
          ),
    ),
    GoRoute(
      path: AmbientSoundsRoutes.timer,
      builder: (BuildContext context, GoRouterState state) =>
          BlocProvider<AmbientSoundsCubit>(
            create: (BuildContext context) =>
                AmbientSoundsCubit(_dependencies.service),
            child: SleepTimerScreen(
              wallClock: _dependencies.wallClock,
              onBack: () => _leave(context),
            ),
          ),
    ),
  ];

  /// Vuelve atrás o, si es la primera pantalla, a los sonidos.
  static void _leave(BuildContext context) {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(AmbientSoundsRoutes.base);
    }
  }

  @override
  Future<void> dispose() async {
    _tickTimer?.cancel();
    _tickTimer = null;
    _localization.languageCode.removeListener(_onLanguageChanged);
    unawaited(_timeFormatSubscription?.cancel());
    _timeFormatSubscription = null;
    if (_locator.hasScope(pluginId)) {
      await _locator.dropScope(pluginId);
    }
  }
}
