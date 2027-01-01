import 'dart:async';

import 'package:core_alarm_scheduler/core_alarm_scheduler.dart';
import 'package:core_alarm_scheduler/testing.dart';
import 'package:core_audio/core_audio.dart';
import 'package:core_audio/testing.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:core_di/core_di.dart';
import 'package:core_ui/core_ui.dart';
import 'package:core_utils/core_utils.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:kitchen_timer_domain/kitchen_timer_domain.dart';
import 'package:kitchen_timer_domain/testing.dart';
import 'package:plugin_kitchen_timer/plugin_kitchen_timer.dart';

/// Ejemplo del plugin de cocina: temporizadores, alarmas y sonido en memoria,
/// con el reloj de verdad. Cada botón deja la cocina como en una pantalla de
/// Penpot y la vista previa dibuja los bloques que saldrían en el reloj.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  registerDesignSystemLicenses();
  final ExampleWorld world = ExampleWorld();
  await world.start();
  runApp(KitchenTimerExampleApp(world: world));
}

/// Un temporizador de un escenario: le quedan [remaining] de [duration]; en
/// pausa si [paused].
class ExampleTimer {
  const ExampleTimer(
    this.name,
    this.duration,
    this.remaining, {
    this.paused = false,
  });

  final String name;
  final Duration duration;
  final Duration remaining;
  final bool paused;
}

/// Una situación de 05.x.
class ExampleScenario {
  const ExampleScenario({required this.label, required this.timers});

  final String label;
  final List<ExampleTimer> timers;

  static const List<ExampleScenario> all = <ExampleScenario>[
    ExampleScenario(label: '05.1 · vacía', timers: <ExampleTimer>[]),
    ExampleScenario(
      label: '05.2 · tres',
      timers: <ExampleTimer>[
        ExampleTimer(
          'Pasta',
          Duration(minutes: 10),
          Duration(minutes: 8, seconds: 24),
        ),
        ExampleTimer(
          'Arroz',
          Duration(minutes: 18),
          Duration(minutes: 14, seconds: 52),
        ),
        ExampleTimer(
          'Huevos',
          Duration(minutes: 7),
          Duration(minutes: 3, seconds: 10),
          paused: true,
        ),
      ],
    ),
    ExampleScenario(
      label: '05.2b · uno',
      timers: <ExampleTimer>[
        ExampleTimer(
          'Pasta',
          Duration(minutes: 10),
          Duration(minutes: 8, seconds: 24),
        ),
      ],
    ),
    ExampleScenario(
      label: '05.5 · en 5 s',
      timers: <ExampleTimer>[
        ExampleTimer('Pasta', Duration(minutes: 10), Duration(seconds: 5)),
      ],
    ),
    ExampleScenario(
      label: '05.6 · dos en 5 s',
      timers: <ExampleTimer>[
        ExampleTimer('Pasta', Duration(minutes: 10), Duration(seconds: 5)),
        ExampleTimer('Huevos', Duration(minutes: 7), Duration(seconds: 5)),
      ],
    ),
  ];
}

/// Todo lo que el ejemplo pone en memoria.
class ExampleWorld {
  ExampleWorld({
    Clock clock = const SystemClock(),
    Duration? tickEvery = const Duration(seconds: 1),
  }) : _clock = clock,
       _tickEvery = tickEvery;

  final Clock _clock;
  final Duration? _tickEvery;
  final ServiceLocator locator = ServiceLocator.instance;
  final InMemoryKitchenTimerRepository repository =
      InMemoryKitchenTimerRepository();
  late final InMemoryAlarmScheduler scheduler = InMemoryAlarmScheduler(
    clock: _clock,
  );
  final InMemoryAudioPlayback player = InMemoryAudioPlayback();
  late final KitchenTimerPlugin plugin = KitchenTimerPlugin(
    locator: locator,
    tickEvery: _tickEvery,
  );
  int _nextId = 1;

  Future<void> start() async {
    locator
      ..registerSingleton<KitchenTimerRepository>(repository)
      ..registerSingleton<AlarmScheduler>(scheduler)
      ..registerSingleton<AudioPlayback>(player)
      ..registerSingleton<Clock>(_clock);
    await plugin.initialize();
  }

  /// Quita los temporizadores y pone los de [scenario].
  Future<void> apply(ExampleScenario scenario) async {
    final DateTime now = _clock.nowUtc();
    for (final KitchenTimer timer in await repository.getTimers()) {
      await repository.deleteTimer(timer.id);
    }
    for (int index = 0; index < scenario.timers.length; index++) {
      final ExampleTimer timer = scenario.timers[index];
      final String id = 'ejemplo-${_nextId++}';
      final DateTime createdAt = now
          .subtract(timer.duration - timer.remaining)
          .add(Duration(milliseconds: index));
      await repository.saveTimer(
        timer.paused
            ? KitchenTimer.paused(
                id: id,
                name: timer.name,
                duration: timer.duration,
                pausedRemaining: timer.remaining,
                createdAt: createdAt,
              )
            : KitchenTimer.running(
                id: id,
                name: timer.name,
                duration: timer.duration,
                endsAt: now.add(timer.remaining),
                createdAt: createdAt,
              ),
      );
    }
  }

  Future<void> dispose() async {
    await plugin.dispose();
    await locator.reset();
  }
}

class KitchenTimerExampleApp extends StatefulWidget {
  const KitchenTimerExampleApp({super.key, required this.world});

  final ExampleWorld world;

  @override
  State<KitchenTimerExampleApp> createState() => _KitchenTimerExampleAppState();
}

class _KitchenTimerExampleAppState extends State<KitchenTimerExampleApp> {
  late final GoRouter _router = GoRouter(
    routes: <RouteBase>[
      GoRoute(
        path: '/',
        builder: (BuildContext context, GoRouterState state) =>
            _Controls(world: widget.world),
      ),
      ...widget.world.plugin.routes,
    ],
  );

  @override
  void dispose() {
    _router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => MaterialApp.router(
    title: 'Cocina',
    debugShowCheckedModeBanner: false,
    theme: AppTheme.light,
    darkTheme: AppTheme.dark,
    localizationsDelegates: LocalizationCoordinator.localizationsDelegates,
    supportedLocales: LocalizationCoordinator.supportedLocales,
    routerConfig: _router,
  );
}

/// Inicio del ejemplo: una fila de situaciones, los bloques que saldrían en
/// el reloj y los accesos a la cocina y al aviso.
class _Controls extends StatefulWidget {
  const _Controls({required this.world});

  final ExampleWorld world;

  @override
  State<_Controls> createState() => _ControlsState();
}

class _ControlsState extends State<_Controls> {
  final List<StreamSubscription<Object?>> _subscriptions =
      <StreamSubscription<Object?>>[];
  List<AmbientAlert> _alerts = const <AmbientAlert>[];
  List<AmbientStatus> _statuses = const <AmbientStatus>[];

  KitchenTimerPlugin get _plugin => widget.world.plugin;

  @override
  void initState() {
    super.initState();
    _subscriptions
      ..add(
        _plugin.watchAlerts().listen(
          (List<AmbientAlert> alerts) => setState(() => _alerts = alerts),
        ),
      )
      ..add(
        _plugin.watchStatuses().listen(
          (List<AmbientStatus> statuses) =>
              setState(() => _statuses = statuses),
        ),
      );
  }

  @override
  void dispose() {
    for (final StreamSubscription<Object?> subscription in _subscriptions) {
      unawaited(subscription.cancel());
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final AmbientResolution resolution = AmbientAlertResolver.resolve(
      alerts: _alerts,
      statuses: _statuses,
    );
    final AmbientAlert? fullScreen = resolution.fullScreen;
    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.s800),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: AppSpacing.s400,
            children: <Widget>[
              Wrap(
                spacing: AppSpacing.s400,
                runSpacing: AppSpacing.s400,
                children: <Widget>[
                  for (final ExampleScenario scenario in ExampleScenario.all)
                    AppButton(
                      label: scenario.label,
                      icon: AppIcons.timer,
                      variant: AppButtonVariant.secondary,
                      onPressed: () => unawaited(widget.world.apply(scenario)),
                    ),
                  AppButton(
                    label: 'Cocina',
                    icon: AppIcons.timer,
                    onPressed: () => context.push(KitchenRoutes.base),
                  ),
                  if (fullScreen != null)
                    AppButton(
                      label: 'Ver el aviso',
                      icon: AppIcons.bellRing,
                      onPressed: () => context.push(
                        fullScreen.route ?? KitchenRoutes.finished,
                      ),
                    ),
                ],
              ),
              Wrap(
                spacing: AppSpacing.s400,
                runSpacing: AppSpacing.s400,
                children: <Widget>[
                  for (final AmbientStatus status in resolution.statuses)
                    SizedBox(
                      width: 140,
                      child: AppStatusBlock(
                        icon:
                            AppIcons.byCodepoint(status.icon.codePoint) ??
                            AppIcons.info,
                        value: status.label,
                        label: status.detail ?? '',
                        tone: AppTone.surface,
                        urgency: switch (status.urgency) {
                          AmbientUrgency.normal => AppUrgency.normal,
                          AmbientUrgency.warning => AppUrgency.warning,
                          AmbientUrgency.urgent => AppUrgency.urgent,
                        },
                        semanticLabel: status.semanticLabel,
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
