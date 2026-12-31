import 'dart:async';

import 'package:agenda_domain/agenda_domain.dart';
import 'package:agenda_domain/testing.dart';
import 'package:clock_contract/clock_contract.dart';
import 'package:clock_contract/testing.dart';
import 'package:core_alarm_scheduler/core_alarm_scheduler.dart';
import 'package:core_alarm_scheduler/testing.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:core_di/core_di.dart';
import 'package:core_ui/core_ui.dart';
import 'package:core_utils/core_utils.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:plugin_agenda/plugin_agenda.dart';
import 'package:wall_clock/wall_clock.dart';

/// Ejemplo del plugin de agenda: datos y alarmas en memoria, con el reloj de
/// verdad. Cada botón deja la agenda como en una pantalla de Penpot (los avisos
/// llegan al cambiar el minuto) y la vista previa dibuja los bloques que
/// saldrían en el reloj. No suena.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  registerDesignSystemLicenses();
  final ExampleWorld world = ExampleWorld();
  await world.start();
  runApp(AgendaExampleApp(world: world));
}

/// Algo de la agenda de un escenario, a [offset] de ahora. Con [length] es un
/// evento; sin él, un recordatorio.
class ExampleItem {
  const ExampleItem(
    this.name,
    this.offset, {
    this.length,
    this.isDaily = false,
  });

  final String name;
  final Duration offset;
  final Duration? length;
  final bool isDaily;
}

/// Una situación de 10.x.
class ExampleScenario {
  const ExampleScenario({required this.label, required this.items});

  final String label;
  final List<ExampleItem> items;

  static const List<ExampleScenario> all = <ExampleScenario>[
    ExampleScenario(label: '10.2 · vacía', items: <ExampleItem>[]),
    ExampleScenario(
      label: '10.1 · con cosas',
      items: <ExampleItem>[
        ExampleItem('Regar las plantas', Duration(minutes: -30)),
        ExampleItem('Sacar la basura', Duration(minutes: 90), isDaily: true),
        ExampleItem(
          'Cita médica',
          Duration(days: 2),
          length: Duration(hours: 1),
        ),
      ],
    ),
    ExampleScenario(
      label: '10.10 · en un minuto',
      items: <ExampleItem>[
        ExampleItem('Sacar la basura', Duration(minutes: 1)),
      ],
    ),
    ExampleScenario(
      label: '10.11 · en un minuto',
      items: <ExampleItem>[
        ExampleItem(
          'Cita médica',
          Duration(minutes: 61),
          length: Duration(hours: 1),
        ),
      ],
    ),
  ];
}

/// Todo lo que el ejemplo pone en memoria.
class ExampleWorld {
  ExampleWorld({
    Clock clock = const SystemClock(),
    WallClock wallClock = const SystemWallClock(),
    Duration? tickEvery = const Duration(seconds: 1),
  }) : _clock = clock,
       _wallClock = wallClock,
       _tickEvery = tickEvery;

  final Clock _clock;
  final WallClock _wallClock;
  final Duration? _tickEvery;
  final ServiceLocator locator = ServiceLocator.instance;
  final InMemoryAgendaRepository repository = InMemoryAgendaRepository();
  final InMemoryNightHoursQuery nightHours = InMemoryNightHoursQuery();
  late final InMemoryAlarmScheduler scheduler = InMemoryAlarmScheduler(
    clock: _clock,
  );
  late final AgendaPlugin plugin = AgendaPlugin(
    locator: locator,
    tickEvery: _tickEvery,
  );
  int _nextId = 1;

  Future<void> start() async {
    locator
      ..registerSingleton<AgendaRepository>(repository)
      ..registerSingleton<AlarmScheduler>(scheduler)
      ..registerSingleton<NightHoursQuery>(nightHours)
      ..registerSingleton<WallClock>(_wallClock)
      ..registerSingleton<Clock>(_clock);
    await plugin.initialize();
  }

  /// Vacía la agenda y pone lo de [scenario].
  Future<void> apply(ExampleScenario scenario) async {
    for (final AgendaEntry entry in await repository.getEntries()) {
      await repository.deleteEntry(entry.item.id);
    }
    await repository.saveEntries(<AgendaEntry>[
      for (final ExampleItem item in scenario.items) _entryOf(item),
    ]);
  }

  AgendaEntry _entryOf(ExampleItem example) {
    final DateTime now = _clock.nowUtc();
    final DateTime start = _wallClock.toLocal(now.add(example.offset));
    final String id = 'ejemplo-${_nextId++}';
    final AgendaTime time = _timeOf(start);
    final AgendaRepeat repeat = example.isDaily
        ? const RepeatsDaily()
        : const NeverRepeats();
    final Duration? length = example.length;
    final AgendaItem item = length == null
        ? AgendaItem.reminder(
            id: id,
            name: example.name,
            firstDay: CalendarDay.of(start),
            time: time,
            repeat: repeat,
          )
        : AgendaItem.event(
            id: id,
            name: example.name,
            firstDay: CalendarDay.of(start),
            time: time,
            endTime: _timeOf(start.add(length)),
            repeat: repeat,
          );
    return AgendaEntry(
      item: item,
      scheduledFrom: now.subtract(const Duration(days: 1)),
    );
  }

  static AgendaTime _timeOf(DateTime local) =>
      AgendaTime(local.hour, local.minute);

  Future<void> dispose() async {
    await plugin.dispose();
    await locator.reset();
  }
}

class AgendaExampleApp extends StatefulWidget {
  const AgendaExampleApp({super.key, required this.world});

  final ExampleWorld world;

  @override
  State<AgendaExampleApp> createState() => _AgendaExampleAppState();
}

class _AgendaExampleAppState extends State<AgendaExampleApp> {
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
    title: 'Agenda',
    debugShowCheckedModeBanner: false,
    theme: AppTheme.light,
    darkTheme: AppTheme.dark,
    localizationsDelegates: LocalizationCoordinator.localizationsDelegates,
    supportedLocales: LocalizationCoordinator.supportedLocales,
    routerConfig: _router,
  );
}

/// Inicio del ejemplo: una fila de situaciones, los bloques que saldrían en
/// el reloj y los accesos a la agenda y al aviso.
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

  AgendaPlugin get _plugin => widget.world.plugin;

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
                      icon: AppIcons.calendar,
                      variant: AppButtonVariant.secondary,
                      onPressed: () => unawaited(widget.world.apply(scenario)),
                    ),
                  AppButton(
                    label: 'Agenda',
                    icon: AppIcons.calendar,
                    onPressed: () => context.push(AgendaRoutes.base),
                  ),
                  if (fullScreen != null)
                    AppButton(
                      label: 'Ver el aviso',
                      icon: AppIcons.bellRing,
                      onPressed: () =>
                          context.push(fullScreen.route ?? AgendaRoutes.alert),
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
                        maxLabelLines: 2,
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
