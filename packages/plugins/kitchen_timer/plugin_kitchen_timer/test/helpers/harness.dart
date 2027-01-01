import 'package:core_alarm_scheduler/core_alarm_scheduler.dart';
import 'package:core_alarm_scheduler/testing.dart';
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
import 'package:kitchen_timer_domain/kitchen_timer_domain.dart';
import 'package:kitchen_timer_domain/testing.dart';
import 'package:plugin_kitchen_timer/plugin_kitchen_timer.dart';
import 'package:plugin_kitchen_timer/src/kitchen_timer_dependencies.dart';
import 'package:wall_clock/wall_clock.dart';

const WallClock bogota = FixedOffsetWallClock(Duration(hours: -5));

/// Hora local de Bogotá del 18 de noviembre de 2026.
DateTime local(int hour, int minute, [int second = 0]) => bogota
    .localToUtc(2026, 11, 18, hour, minute)
    .add(Duration(seconds: second));

/// Ids previsibles: «id-1», «id-2»…
class SequentialIds implements IdGenerator {
  int _next = 1;

  @override
  String newId() => 'id-${_next++}';
}

/// El plugin con dobles en memoria, como lo compondría una app.
class Harness {
  Harness({
    DateTime? now,
    AlarmPermissions permissions = AlarmPermissions.granted,
  }) : clock = FixedClock(now ?? local(13, 32)) {
    scheduler = InMemoryAlarmScheduler(clock: clock, permissions: permissions);
  }

  final ServiceLocator locator = ServiceLocator();
  final FixedClock clock;
  late final InMemoryAlarmScheduler scheduler;
  final InMemoryKitchenTimerRepository repository =
      InMemoryKitchenTimerRepository();
  final InMemoryAudioPlayback player = InMemoryAudioPlayback();
  final EventBus events = EventBus();
  final SequentialIds ids = SequentialIds();
  final LocalizationCoordinator localization = LocalizationCoordinator();
  late final KitchenTimerPlugin plugin = KitchenTimerPlugin(
    locator: locator,
    localization: localization,
    tickEvery: null,
  );

  /// Guarda [timers] antes de arrancar, como si vinieran de antes de un
  /// reinicio.
  Future<void> start({
    List<KitchenTimer> timers = const <KitchenTimer>[],
    bool withAudio = true,
  }) async {
    for (final KitchenTimer timer in timers) {
      await repository.saveTimer(timer);
    }
    locator
      ..registerSingleton<KitchenTimerRepository>(repository)
      ..registerSingleton<AlarmScheduler>(scheduler)
      ..registerSingleton<Clock>(clock)
      ..registerSingleton<IdGenerator>(ids)
      ..registerSingleton<WallClock>(bogota)
      ..registerSingleton<EventBus>(events);
    if (withAudio) {
      locator.registerSingleton<AudioPlayback>(player);
    }
    await plugin.initialize();
  }

  /// Avanza el reloj [by] y da un tic.
  void advance(Duration by) {
    clock.advance(by);
    tick();
  }

  KitchenTimerDependencies get dependencies =>
      locator.get<KitchenTimerDependencies>();

  void tick() => dependencies.service.tick();

  Future<void> dispose() async {
    await plugin.dispose();
    await locator.reset();
    await repository.close();
    await scheduler.close();
    await player.dispose();
    await events.dispose();
  }

  /// Monta las rutas del plugin a [size] (891 × 411, el de Penpot),
  /// empezando en [location]. [topInset] es la barra de estado.
  Future<GoRouter> pump(
    WidgetTester tester,
    String location, {
    ThemeData? theme,
    AppTone? tone,
    Size size = const Size(AppLayout.screenWidth, AppLayout.screenHeight),
    double topInset = 0,
  }) async {
    tester.view
      ..physicalSize = size
      ..devicePixelRatio = 1
      ..padding = FakeViewPadding(top: topInset)
      ..viewPadding = FakeViewPadding(top: topInset);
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
      MaterialApp.router(
        debugShowCheckedModeBanner: false,
        theme: theme ?? AppTheme.light,
        routerConfig: router,
        builder: (BuildContext context, Widget? child) =>
            tone == null ? child! : AppToneScope(tone: tone, child: child!),
      ),
    );
    await tester.pump();
    await tester.pump();
    return router;
  }
}
