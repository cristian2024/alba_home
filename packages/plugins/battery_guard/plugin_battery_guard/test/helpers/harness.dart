import 'package:alarm_contract/alarm_contract.dart';
import 'package:alarm_contract/testing.dart';
import 'package:battery_guard_domain/battery_guard_domain.dart';
import 'package:battery_guard_domain/testing.dart';
import 'package:core_battery/core_battery.dart';
import 'package:core_battery/testing.dart';
import 'package:core_di/core_di.dart';
import 'package:core_ui/core_ui.dart';
import 'package:core_utils/core_utils.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:plugin_battery_guard/plugin_battery_guard.dart';
import 'package:wall_clock/wall_clock.dart';

const WallClock bogota = FixedOffsetWallClock(Duration(hours: -5));

/// Hora local de Bogotá del 18 de noviembre de 2026 (o del día [day]).
DateTime local(int hour, int minute, {int day = 18}) =>
    bogota.localToUtc(2026, 11, day, hour, minute);

/// Una lectura sin cargador.
BatteryStatus unplugged(int level, {double temperature = 30}) => BatteryStatus(
  level: level,
  state: BatteryChargeState.discharging,
  temperatureCelsius: temperature,
);

/// Una lectura con el cargador puesto.
BatteryStatus charging(int level, {double temperature = 30}) => BatteryStatus(
  level: level,
  state: BatteryChargeState.charging,
  temperatureCelsius: temperature,
);

/// La alarma de las 6:30 del 19 de noviembre.
NextAlarm alarmAt630() =>
    NextAlarm(alarmId: 'a1', ringsAt: local(6, 30, day: 19), label: '');

/// El plugin con dobles en memoria, como lo compondría una app.
class Harness {
  Harness({DateTime? now, BatteryStatus? status, NextAlarm? next})
    : clock = FixedClock(now ?? local(21, 5)),
      reader = InMemoryBatteryReader(initial: status ?? unplugged(64)),
      nextAlarm = InMemoryNextAlarmQuery(next: next);

  final ServiceLocator locator = ServiceLocator();
  final FixedClock clock;
  final InMemoryBatteryReader reader;
  final InMemoryBatteryThresholdsRepository repository =
      InMemoryBatteryThresholdsRepository();
  final InMemoryNextAlarmQuery nextAlarm;
  final LocalizationCoordinator localization = LocalizationCoordinator();
  late final BatteryGuardPlugin plugin = BatteryGuardPlugin(
    locator: locator,
    localization: localization,
    refreshEvery: null,
  );

  Future<void> start({bool withAlarm = true}) async {
    locator
      ..registerSingleton<BatteryReader>(reader)
      ..registerSingleton<BatteryThresholdsRepository>(repository)
      ..registerSingleton<Clock>(clock)
      ..registerSingleton<WallClock>(bogota);
    if (withAlarm) {
      locator.registerSingleton<NextAlarmQuery>(nextAlarm);
    }
    await plugin.initialize();
  }

  Future<void> dispose() async {
    await plugin.dispose();
    await locator.reset();
    await reader.close();
    await repository.close();
    await nextAlarm.close();
  }

  /// Monta las rutas del plugin a 891 × 411, empezando en [location].
  Future<GoRouter> pump(
    WidgetTester tester,
    String location, {
    ThemeData? theme,
    AppTone? tone,
  }) async {
    tester.view
      ..physicalSize = const Size(AppLayout.screenWidth, AppLayout.screenHeight)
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
