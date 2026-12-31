import 'package:agenda_domain/agenda_domain.dart';
import 'package:agenda_domain/testing.dart';
import 'package:clock_contract/clock_contract.dart';
import 'package:clock_contract/testing.dart';
import 'package:core_alarm_scheduler/core_alarm_scheduler.dart';
import 'package:core_alarm_scheduler/testing.dart';
import 'package:core_di/core_di.dart';
import 'package:core_ui/core_ui.dart';
import 'package:core_utils/core_utils.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:plugin_agenda/plugin_agenda.dart';
import 'package:plugin_agenda/src/agenda_dependencies.dart';
import 'package:plugin_agenda/src/domain/agenda_board.dart';
import 'package:plugin_agenda/src/domain/agenda_service.dart';
import 'package:wall_clock/wall_clock.dart';

const WallClock bogota = FixedOffsetWallClock(Duration(hours: -5));

/// Hora local de Bogotá del [day] de noviembre de 2026; el 18 es miércoles y
/// «hoy» en los tests.
DateTime local(int hour, int minute, {int day = 18, int second = 0}) => bogota
    .localToUtc(2026, 11, day, hour, minute)
    .add(Duration(seconds: second));

/// Día de calendario de noviembre de 2026.
DateTime november(int day) => DateTime.utc(2026, 11, day);

/// Ids previsibles: «id-1», «id-2»…
class SequentialIds implements IdGenerator {
  int _next = 1;

  @override
  String newId() => 'id-${_next++}';
}

AgendaItem reminder(
  String name, {
  int day = 18,
  int hour = 20,
  int minute = 0,
  AgendaRepeat repeat = const NeverRepeats(),
  bool soundsAtNight = false,
}) => AgendaItem.reminder(
  id: name,
  name: name,
  firstDay: november(day),
  time: AgendaTime(hour, minute),
  repeat: repeat,
  soundsAtNight: soundsAtNight,
);

AgendaItem event(
  String name, {
  int day = 18,
  int from = 15,
  int to = 16,
  AgendaAlert alert = AgendaAlert.oneHour,
  AgendaRepeat repeat = const NeverRepeats(),
}) => AgendaItem.event(
  id: name,
  name: name,
  firstDay: november(day),
  time: AgendaTime(from, 0),
  endTime: AgendaTime(to, 0),
  alert: alert,
  repeat: repeat,
);

/// Guardado desde la mañana del 18.
AgendaEntry entry(AgendaItem item, {DateTime? from}) =>
    AgendaEntry(item: item, scheduledFrom: from ?? local(0, 0, day: 1));

/// El plugin con dobles en memoria, como lo compondría una app.
class Harness {
  Harness({DateTime? now, this.holdAlerts})
    : clock = FixedClock(now ?? local(13, 34)) {
    scheduler = InMemoryAlarmScheduler(clock: clock);
  }

  final Stream<bool>? holdAlerts;
  final ServiceLocator locator = ServiceLocator();
  final FixedClock clock;
  late final InMemoryAlarmScheduler scheduler;
  final InMemoryAgendaRepository repository = InMemoryAgendaRepository();
  final InMemoryNightHoursQuery nightHours = InMemoryNightHoursQuery();
  final LocalizationCoordinator localization = LocalizationCoordinator();
  late final AgendaPlugin plugin = AgendaPlugin(
    locator: locator,
    localization: localization,
    holdAlerts: holdAlerts,
    tickEvery: null,
  );

  Future<void> start([
    List<AgendaEntry> entries = const <AgendaEntry>[],
  ]) async {
    await repository.saveEntries(entries);
    locator
      ..registerSingleton<AgendaRepository>(repository)
      ..registerSingleton<AlarmScheduler>(scheduler)
      ..registerSingleton<NightHoursQuery>(nightHours)
      ..registerSingleton<Clock>(clock)
      ..registerSingleton<IdGenerator>(SequentialIds())
      ..registerSingleton<WallClock>(bogota);
    await plugin.initialize();
    await settle();
  }

  AgendaDependencies get dependencies => locator.get<AgendaDependencies>();
  AgendaService get service => dependencies.service;
  AgendaBoard get board => service.current;

  /// Deja que terminen los guardados y los avisos entre streams.
  Future<void> settle() async {
    for (int turn = 0; turn < 40; turn++) {
      await Future<void>.value();
    }
  }

  /// Pone el reloj en [now] y da un tic.
  Future<void> goTo(DateTime now) async {
    clock.advance(now.difference(clock.nowUtc()));
    service.tick();
    await settle();
  }

  /// Los ids programados y a qué hora local, sin el prefijo.
  Future<Map<String, String>> scheduled() async => <String, String>{
    for (final ScheduledAlarm alarm in await scheduler.scheduled())
      alarm.title: bogota.toLocal(alarm.at).toIso8601String().substring(8, 16),
  };

  Future<void> dispose() async {
    await plugin.dispose();
    await locator.reset();
    await repository.close();
    await nightHours.close();
    await scheduler.close();
  }

  /// Monta las rutas del plugin a [size] (891 × 411, el de Penpot), empezando
  /// en [location].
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
    await tester.pumpAndSettle();
    return router;
  }
}
