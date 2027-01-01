import 'dart:async';

import 'package:alarm_contract/alarm_contract.dart';
import 'package:alarm_contract/testing.dart';
import 'package:battery_guard_domain/battery_guard_domain.dart';
import 'package:battery_guard_domain/testing.dart';
import 'package:core_battery/core_battery.dart';
import 'package:core_battery/testing.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:core_di/core_di.dart';
import 'package:core_ui/core_ui.dart';
import 'package:core_utils/core_utils.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:plugin_battery_guard/plugin_battery_guard.dart';

/// Ejemplo del plugin de batería: batería, umbrales y próxima alarma en
/// memoria. Cada botón pone la batería como en una pantalla de Penpot y la
/// vista previa dibuja el banner y los bloques que ganarían en el reloj.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  registerDesignSystemLicenses();
  final ExampleWorld world = ExampleWorld();
  await world.start();
  runApp(BatteryGuardExampleApp(world: world));
}

/// Una situación de 07.x: la batería y la hora.
class ExampleScenario {
  const ExampleScenario({
    required this.label,
    required this.status,
    required this.hour,
    required this.minute,
  });

  final String label;
  final BatteryStatus status;
  final int hour;
  final int minute;

  static const List<ExampleScenario> all = <ExampleScenario>[
    ExampleScenario(
      label: '07.1 · 80 %',
      status: BatteryStatus(
        level: 80,
        state: BatteryChargeState.charging,
        temperatureCelsius: 31,
      ),
      hour: 16,
      minute: 20,
    ),
    ExampleScenario(
      label: '07.2 · 18 %',
      status: BatteryStatus(
        level: 18,
        state: BatteryChargeState.discharging,
        temperatureCelsius: 30,
      ),
      hour: 6,
      minute: 0,
    ),
    ExampleScenario(
      label: '07.3 · 5 %',
      status: BatteryStatus(
        level: 5,
        state: BatteryChargeState.discharging,
        temperatureCelsius: 30,
      ),
      hour: 21,
      minute: 5,
    ),
    ExampleScenario(
      label: '07.4 · 43 °C',
      status: BatteryStatus(
        level: 60,
        state: BatteryChargeState.charging,
        temperatureCelsius: 43,
      ),
      hour: 14,
      minute: 10,
    ),
    ExampleScenario(
      label: '07.5 · 22 %',
      status: BatteryStatus(
        level: 22,
        state: BatteryChargeState.discharging,
        temperatureCelsius: 30,
      ),
      hour: 22,
      minute: 10,
    ),
    ExampleScenario(
      label: '64 %',
      status: BatteryStatus(
        level: 64,
        state: BatteryChargeState.discharging,
        temperatureCelsius: 30,
      ),
      hour: 12,
      minute: 0,
    ),
  ];
}

/// Todo lo que el ejemplo pone en memoria. La alarma es la próxima de las
/// 6:30.
///
/// Empieza en la última situación, con su batería y su hora, no con la real:
/// el plugin aprende cuánto baja la batería por hora, y de madrugada el 22 %
/// parecería una bajada lenta que sí llega a la alarma. De [now] (la hora
/// real si falta) solo sale el día.
class ExampleWorld {
  ExampleWorld({
    Duration? refreshEvery = const Duration(minutes: 1),
    DateTime? now,
  }) : _refreshEvery = refreshEvery,
       _today = now ?? DateTime.now();

  static final ExampleScenario _initial = ExampleScenario.all.last;

  final Duration? _refreshEvery;
  final DateTime _today;
  final ServiceLocator locator = ServiceLocator.instance;
  late final FixedClock clock = FixedClock(
    _todayAt(_initial.hour, _initial.minute),
  );
  final InMemoryBatteryReader reader = InMemoryBatteryReader(
    initial: _initial.status,
  );
  final InMemoryBatteryThresholdsRepository repository =
      InMemoryBatteryThresholdsRepository();
  final InMemoryNextAlarmQuery nextAlarm = InMemoryNextAlarmQuery();
  late final BatteryGuardPlugin plugin = BatteryGuardPlugin(
    locator: locator,
    refreshEvery: _refreshEvery,
  );

  Future<void> start() async {
    locator
      ..registerSingleton<BatteryReader>(reader)
      ..registerSingleton<BatteryThresholdsRepository>(repository)
      ..registerSingleton<Clock>(clock)
      ..registerSingleton<NextAlarmQuery>(nextAlarm);
    await plugin.initialize();
  }

  /// Pone la hora y la batería de [scenario] (la hora antes, porque cada
  /// lectura recalcula los avisos con la hora de ahora).
  void apply(ExampleScenario scenario) {
    final DateTime now = _todayAt(scenario.hour, scenario.minute);
    clock.advance(now.difference(clock.nowUtc()));
    final DateTime todayAlarm = _todayAt(6, 30);
    nextAlarm.next = NextAlarm(
      alarmId: 'ejemplo',
      ringsAt: todayAlarm.isAfter(now)
          ? todayAlarm
          : todayAlarm.add(const Duration(days: 1)),
      label: '',
    );
    reader.set(scenario.status);
  }

  DateTime _todayAt(int hour, int minute) =>
      DateTime(_today.year, _today.month, _today.day, hour, minute).toUtc();
}

class BatteryGuardExampleApp extends StatefulWidget {
  const BatteryGuardExampleApp({super.key, required this.world});

  final ExampleWorld world;

  @override
  State<BatteryGuardExampleApp> createState() => _BatteryGuardExampleAppState();
}

class _BatteryGuardExampleAppState extends State<BatteryGuardExampleApp> {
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
    title: 'Batería',
    debugShowCheckedModeBanner: false,
    theme: AppTheme.light,
    darkTheme: AppTheme.dark,
    localizationsDelegates: LocalizationCoordinator.localizationsDelegates,
    supportedLocales: LocalizationCoordinator.supportedLocales,
    routerConfig: _router,
  );
}

/// Inicio del ejemplo: una fila de situaciones, la vista previa del reloj y
/// los accesos a la pantalla crítica y a los umbrales.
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

  BatteryGuardPlugin get _plugin => widget.world.plugin;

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
    final AmbientAlert? banner = resolution.banner;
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
                      icon: AppIcons.battery,
                      variant: AppButtonVariant.secondary,
                      onPressed: () => widget.world.apply(scenario),
                    ),
                  AppButton(
                    label: 'Avisos de batería',
                    icon: AppIcons.settings,
                    onPressed: () => context.push(BatteryGuardRoutes.settings),
                  ),
                  if (fullScreen != null)
                    AppButton(
                      label: 'Ver la crítica',
                      icon: AppIcons.batteryAlert,
                      onPressed: () =>
                          context.push(BatteryGuardRoutes.critical),
                    ),
                ],
              ),
              if (banner != null)
                _PreviewBanner(
                  alert: banner,
                  onAction: (String actionId) =>
                      _plugin.onAction(banner.id, actionId),
                ),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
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

/// El banner que ganaría en el reloj.
class _PreviewBanner extends StatelessWidget {
  const _PreviewBanner({required this.alert, required this.onAction});

  final AmbientAlert alert;
  final ValueChanged<String> onAction;

  @override
  Widget build(BuildContext context) {
    final AmbientAlertAction? action = alert.actions.firstOrNull;
    return AppAlertBanner(
      icon: AppIcons.byCodepoint(alert.icon.codePoint) ?? AppIcons.info,
      title: alert.title,
      message: alert.message ?? '',
      actionLabel: action?.label ?? '',
      onAction: action == null ? null : () => onAction(action.id),
      variant: alert.urgency == AmbientUrgency.normal
          ? AppBannerVariant.info
          : AppBannerVariant.warning,
    );
  }
}
