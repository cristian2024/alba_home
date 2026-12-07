import 'package:alarm_domain/alarm_domain.dart';
import 'package:alarm_domain/testing.dart';
import 'package:alba/src/alba_app.dart';
import 'package:alba/src/alba_bootstrap.dart';
import 'package:alba/src/alba_composition.dart';
import 'package:battery_guard_domain/battery_guard_domain.dart';
import 'package:battery_guard_domain/testing.dart';
import 'package:clock_domain/clock_domain.dart';
import 'package:clock_domain/testing.dart';
import 'package:core_alarm_scheduler/core_alarm_scheduler.dart';
import 'package:core_alarm_scheduler/testing.dart';
import 'package:core_battery/core_battery.dart';
import 'package:core_battery/testing.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:core_contracts/testing.dart';
import 'package:core_di/core_di.dart';
import 'package:core_ui/core_ui.dart';
import 'package:core_utils/core_utils.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:plugin_alarm/plugin_alarm.dart';
import 'package:plugin_battery_guard/plugin_battery_guard.dart';
import 'package:plugin_clock/plugin_clock.dart';

/// Los adaptadores en memoria, en lugar de Isar, del paquete `alarm` y del
/// lector de batería de Android.
class _InMemoryAdapters implements DependencyModule {
  _InMemoryAdapters(Clock clock) : scheduler = InMemoryAlarmScheduler(clock: clock);

  final InMemoryAlarmRepository repository = InMemoryAlarmRepository();
  final InMemoryAlarmScheduler scheduler;
  final InMemoryNightScheduleRepository schedule = InMemoryNightScheduleRepository();
  final InMemoryBatteryReader battery = InMemoryBatteryReader(
    initial: const BatteryStatus(level: 64, state: BatteryChargeState.discharging, temperatureCelsius: 30),
  );
  final InMemoryBatteryThresholdsRepository thresholds = InMemoryBatteryThresholdsRepository();

  @override
  Future<void> register(ServiceLocator services) async => services
    ..registerSingleton<PluginPreferenceRepository>(InMemoryPluginPreferenceRepository())
    ..registerSingleton<AlarmRepository>(repository)
    ..registerSingleton<AlarmScheduler>(scheduler)
    ..registerSingleton<NightScheduleRepository>(schedule)
    ..registerSingleton<BatteryReader>(battery)
    ..registerSingleton<BatteryThresholdsRepository>(thresholds);
}

/// La alarma de verdad, sin el refresco periódico (en testWidgets queda un
/// temporizador pendiente).
HomePlugin _alarm(ServiceLocator locator, LocalizationCoordinator localization) =>
    AlarmPlugin(locator: locator, localization: localization, refreshEvery: null);

/// El reloj de verdad, sin refresco ni tick periódicos.
HomePlugin _clock(ServiceLocator locator, LocalizationCoordinator localization) => ClockPlugin(
      locator: locator,
      localization: localization,
      settingsRoute: AlarmRoutes.base,
      refreshEvery: null,
      tick: null,
    );

/// La batería de verdad, sin el refresco periódico.
HomePlugin _batteryGuard(ServiceLocator locator, LocalizationCoordinator localization) =>
    BatteryGuardPlugin(locator: locator, localization: localization, refreshEvery: null);

/// Un plugin que falla al iniciar no impide arrancar a los demás.
class _BrokenPlugin extends HomePlugin {
  @override
  String get id => 'broken';
  @override
  String get nameKey => id;
  @override
  String get descriptionKey => id;
  @override
  IconData get icon => AppIcons.x.iconData;
  @override
  String get version => '0.0.0';
  @override
  Future<bool> isAvailable() async => true;
  @override
  Future<void> initialize() => Future<void>.error(StateError('roto'));
  @override
  List<RouteBase> get routes => const <RouteBase>[];
  @override
  Future<void> dispose() async {}
}

void main() {
  late _InMemoryAdapters adapters;
  late AlbaEnvironment environment;

  /// [hour]:[minute] del 18 de noviembre de 2026 en la zona de la máquina.
  DateTime localTime(int hour, int minute) => DateTime(2026, 11, 18, hour, minute).toUtc();

  Future<void> start(WidgetTester tester, {List<Alarm> alarms = const <Alarm>[], int hour = 12, int minute = 0}) async {
    tester.view
      ..physicalSize = const Size(AppLayout.screenWidth, AppLayout.screenHeight)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final FixedClock clock = FixedClock(localTime(hour, minute));
    adapters = _InMemoryAdapters(clock);
    for (final Alarm alarm in alarms) {
      await adapters.repository.saveAlarm(alarm);
    }
    environment = await bootstrapAlba(
      languageCode: 'es',
      adapters: <DependencyModule>[adapters],
      plugins: <AlbaPluginFactory>[
        _clock,
        _alarm,
        _batteryGuard,
        (ServiceLocator l, LocalizationCoordinator c) => _BrokenPlugin(),
      ],
      locator: ServiceLocator(),
      localization: LocalizationCoordinator(),
      clock: clock,
    );
    await tester.pumpWidget(AlbaApp(environment: environment));
    for (int i = 0; i < 4; i++) {
      await tester.pump();
    }
  }

  tearDown(() async {
    await environment.dispose();
    await adapters.repository.close();
    await adapters.scheduler.close();
    await adapters.schedule.close();
    await adapters.battery.close();
    await adapters.thresholds.close();
  });

  testWidgets('arranca en el reloj, sin el plugin que falló', (WidgetTester tester) async {
    await start(tester);

    expect(environment.plugins.map((HomePlugin plugin) => plugin.id), <String>[
      ClockPlugin.pluginId,
      AlarmPlugin.pluginId,
      BatteryGuardPlugin.pluginId,
    ]);
    expect(find.text('12:00'), findsOneWidget);
    expect(find.text('miércoles, 18 de noviembre'), findsOneWidget);
  });

  testWidgets('el reloj muestra la próxima alarma y tocarla abre la lista', (WidgetTester tester) async {
    final Alarm work = Alarm(id: 'work', time: AlarmTime(16, 30), label: 'Trabajo', soundId: 'sunrise');
    await start(tester, alarms: <Alarm>[work]);

    expect(find.text('16:30'), findsOneWidget);
    expect(find.text('Alarma'), findsOneWidget);
    await tester.tap(find.text('16:30'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Trabajo'), findsOneWidget);
  });

  testWidgets('mantener la hora abre, por ahora, la lista de alarmas', (WidgetTester tester) async {
    await start(tester);

    final TestGesture gesture = await tester.startGesture(tester.getCenter(find.byType(AppClockTime)));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 2100));
    await gesture.up();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('No hay alarmas'), findsOneWidget);
  });

  testWidgets('cuando suena una alarma abre su pantalla, esté donde esté la app', (WidgetTester tester) async {
    final Alarm work = Alarm(id: 'work', time: AlarmTime(16, 30), label: 'Trabajo', soundId: 'sunrise');
    await start(tester, alarms: <Alarm>[work]);

    adapters.scheduler.fire(work.id);
    for (int i = 0; i < 5; i++) {
      await tester.pump();
    }
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.text('Mantén para apagar'), findsOneWidget);
  });

  testWidgets('de noche toda la app va en negro y ámbar', (WidgetTester tester) async {
    await start(tester, hour: 23, minute: 17);

    expect(find.text('23:17'), findsOneWidget);
    expect(tester.widget<AppClockTime>(find.byType(AppClockTime)).tone, AppTone.night);
    expect(AppToneScope.of(tester.element(find.byType(AppClockTime))), AppTone.night);
  });

  testWidgets('cambia de idioma con el coordinador', (WidgetTester tester) async {
    await start(tester);

    environment.localization.setLanguage('en');
    for (int i = 0; i < 4; i++) {
      await tester.pump();
    }

    expect(find.text('Wednesday, November 18'), findsOneWidget);
  });

  testWidgets('la batería baja sale como banner y bloque en el reloj', (WidgetTester tester) async {
    await start(tester);

    adapters.battery.set(const BatteryStatus(level: 18, state: BatteryChargeState.discharging, temperatureCelsius: 30));
    for (int i = 0; i < 4; i++) {
      await tester.pump();
    }

    expect(find.text('Batería baja · 18 %'), findsOneWidget);
    expect(find.text('18 %'), findsOneWidget);
    await tester.tap(find.text('Entendido'));
    for (int i = 0; i < 4; i++) {
      await tester.pump();
    }
    expect(find.text('Batería baja · 18 %'), findsNothing);
    expect(find.text('18 %'), findsOneWidget);
  });

  testWidgets('la batería crítica abre su pantalla y «Entendido» vuelve al reloj', (WidgetTester tester) async {
    await start(tester);

    adapters.battery.set(const BatteryStatus(level: 5, state: BatteryChargeState.discharging, temperatureCelsius: 30));
    for (int i = 0; i < 5; i++) {
      await tester.pump();
    }
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Batería crítica · 5 %'), findsOneWidget);

    await tester.tap(find.text('Entendido'));
    for (int i = 0; i < 5; i++) {
      await tester.pump();
    }
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('12:00'), findsOneWidget);
  });
}
