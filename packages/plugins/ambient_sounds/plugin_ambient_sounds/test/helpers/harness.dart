import 'package:ambient_sounds_domain/ambient_sounds_domain.dart';
import 'package:ambient_sounds_domain/testing.dart';
import 'package:core_audio/core_audio.dart';
import 'package:core_audio/testing.dart';
import 'package:core_di/core_di.dart';
import 'package:core_events/core_events.dart';
import 'package:core_ui/core_ui.dart';
import 'package:core_utils/core_utils.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:plugin_ambient_sounds/plugin_ambient_sounds.dart';
import 'package:wall_clock/wall_clock.dart';

const WallClock bogota = FixedOffsetWallClock(Duration(hours: -5));

/// Hora local de Bogotá del 18 de noviembre de 2026.
DateTime local(int hour, int minute) =>
    bogota.localToUtc(2026, 11, 18, hour, minute);

/// El asset de [id] en el catálogo.
String assetOf(String id) => AmbientSoundCatalog.standard
    .firstWhere((AmbientSound sound) => sound.id == id)
    .asset;

/// El plugin con dobles en memoria, como lo compondría una app. A las 23:15,
/// con 30 min de apagado, se apaga a las 23:45 (04.2).
class Harness {
  Harness({
    DateTime? now,
    Set<String> unplayable = const <String>{},
    SoundPreferences? preferences,
  }) : clock = FixedClock(now ?? local(23, 15)),
       playback = InMemoryAudioPlayback(
         unplayableAssets: <String>{
           for (final String id in unplayable) assetOf(id),
         },
       ),
       repository = InMemorySoundPreferencesRepository(
         preferences: preferences,
       );

  final ServiceLocator locator = ServiceLocator();
  final FixedClock clock;
  final InMemoryAudioPlayback playback;
  final InMemorySoundPreferencesRepository repository;
  final EventBus events = EventBus();
  final LocalizationCoordinator localization = LocalizationCoordinator();
  late final AmbientSoundsPlugin plugin = AmbientSoundsPlugin(
    locator: locator,
    localization: localization,
    tickEvery: null,
  );

  Future<void> start() async {
    locator
      ..registerSingleton<AudioPlayback>(playback)
      ..registerSingleton<SoundPreferencesRepository>(repository)
      ..registerSingleton<Clock>(clock)
      ..registerSingleton<WallClock>(bogota)
      ..registerSingleton<EventBus>(events);
    await plugin.initialize();
  }

  Future<void> dispose() async {
    await plugin.dispose();
    await locator.reset();
    await events.dispose();
  }

  /// Monta las rutas del plugin a 891 × 411, empezando en [location].
  Future<GoRouter> pump(
    WidgetTester tester,
    String location, {
    bool night = false,
    Size? size,
  }) async {
    tester.view
      ..physicalSize =
          size ?? const Size(AppLayout.screenWidth, AppLayout.screenHeight)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final GoRouter router = GoRouter(
      initialLocation: location,
      routes: <RouteBase>[
        GoRoute(
          path: '/',
          builder: (BuildContext context, GoRouterState state) =>
              const Scaffold(body: Text('inicio')),
        ),
        ...plugin.routes,
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      AppToneScope(
        tone: night ? AppTone.night : AppTone.surface,
        child: MaterialApp.router(
          debugShowCheckedModeBanner: false,
          theme: night ? AppTheme.night : AppTheme.light,
          routerConfig: router,
        ),
      ),
    );
    await tester.pump();
    await tester.pump();
    return router;
  }
}
