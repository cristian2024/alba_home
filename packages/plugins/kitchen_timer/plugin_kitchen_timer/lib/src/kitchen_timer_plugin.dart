import 'dart:async';

import 'package:core_alarm_scheduler/core_alarm_scheduler.dart';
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
import 'package:kitchen_timer_contract/kitchen_timer_contract.dart';
import 'package:kitchen_timer_domain/kitchen_timer_domain.dart';
import 'package:time_format/time_format.dart';
import 'package:wall_clock/wall_clock.dart';

import 'domain/kitchen_timer_service.dart';
import 'domain/use_cases/kitchen_timer_use_cases.dart';
import 'domain/use_cases/sync_timer_schedule.dart';
import 'i18n/strings.g.dart' as i18n;
import 'kitchen_timer_dependencies.dart';
import 'presentation/common/kitchen_ambient.dart';
import 'presentation/common/kitchen_format.dart';
import 'presentation/edit_saved/edit_saved_time_cubit.dart';
import 'presentation/edit_saved/edit_saved_time_screen.dart';
import 'presentation/finished/finished_screen.dart';
import 'presentation/kitchen/kitchen_cubit.dart';
import 'presentation/kitchen/kitchen_screen.dart';
import 'presentation/kitchen_routes.dart';
import 'presentation/name/timer_name_screen.dart';
import 'presentation/new_timer/new_timer_cubit.dart';
import 'presentation/new_timer/new_timer_screen.dart';
import 'presentation/saved/saved_times_screen.dart';

/// Plugin de cocina: varios temporizadores a la vez.
///
/// Toma del `ServiceLocator` de la app:
/// - `KitchenTimerRepository` y `AlarmScheduler` (obligatorios), que
///   registran los adaptadores que elige la app (`KitchenTimerIsar` y
///   `AlarmSchedulerModule`). Con el `AlarmScheduler` suena aunque la app
///   muera.
/// - `AudioPlayback` (opcional): suena por él con la app abierta si Android no
///   deja programar alarmas exactas.
/// - `Clock`, `IdGenerator`, `WallClock` y `EventBus` (opcionales: si faltan
///   usa los suyos).
///
/// Registra en su scope `ActiveTimersQuery` y publica `TimerFinished`. Para
/// el reloj es [AmbientStatusSource] (un bloque por temporizador) y
/// [AmbientAlertSource] (los terminados a pantalla completa).
class KitchenTimerPlugin extends HomePlugin
    implements HomePluginEntryRoute, AmbientStatusSource, AmbientAlertSource {
  KitchenTimerPlugin({
    required ServiceLocator locator,
    LocalizationCoordinator? localization,
    Duration? tickEvery = const Duration(seconds: 1),
  }) : _locator = locator,
       _localization = localization ?? LocalizationCoordinator.instance,
       _tickEvery = tickEvery;

  static const String pluginId = 'kitchen_timer';

  final ServiceLocator _locator;
  final LocalizationCoordinator _localization;

  /// Cada cuánto avanzan las cuentas atrás; `null`, nunca (los tests lo
  /// hacen a mano con `service.tick()`).
  final Duration? _tickEvery;
  final StreamController<void> _languageChanges =
      StreamController<void>.broadcast();
  StreamSubscription<TimeFormatter>? _timeFormatSubscription;
  Timer? _ticker;

  KitchenTimerDependencies get _dependencies =>
      _locator.get<KitchenTimerDependencies>();

  @override
  String get id => pluginId;

  @override
  String get nameKey => 'kitchen.name';

  @override
  String get descriptionKey => 'kitchen.description';

  @override
  IconData get icon => AppIcons.timer.iconData;

  @override
  String get version => '0.2.3';

  @override
  String get entryRoute => KitchenRoutes.base;

  @override
  Future<bool> isAvailable() async => true;

  /// Registra el idioma y las traducciones del plugin. Es idempotente.
  void registerLocalization() {
    _localization.register(
      pluginId,
      (String code) => i18n.LocaleSettings.setLocaleRawSync(code),
      translate: (String key) {
        final Object? value = i18n.kitchenStrings[key];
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
        final KitchenTimerRepository repository = locator
            .get<KitchenTimerRepository>();
        final AlarmScheduler scheduler = locator.get<AlarmScheduler>();
        final Clock clock = locator.isRegistered<Clock>()
            ? locator.get<Clock>()
            : const SystemClock();
        final IdGenerator ids = locator.isRegistered<IdGenerator>()
            ? locator.get<IdGenerator>()
            : const UuidV4Generator();
        final WallClock wallClock = locator.isRegistered<WallClock>()
            ? locator.get<WallClock>()
            : const SystemWallClock();
        final EventBus events = locator.isRegistered<EventBus>()
            ? locator.get<EventBus>()
            : EventBus();
        final SyncTimerSchedule sync = SyncTimerSchedule(
          repository: repository,
          scheduler: scheduler,
          clock: clock,
          texts: (KitchenTimer timer) => (
            title: KitchenFormat.readyTitle(timer.name),
            body: i18n.kitchenStrings.kitchen.notification.body(
              duration: KitchenFormat.duration(timer.duration),
            ),
            stop: i18n.kitchenStrings.kitchen.notification.stop,
          ),
        );
        await SeedSavedTimes(repository, ids, clock)(
          KitchenFormat.defaultSavedTimes,
        );
        final KitchenTimerService service = KitchenTimerService(
          repository: repository,
          scheduler: scheduler,
          clock: clock,
          events: events,
          fallbackPlayer: locator.isRegistered<AudioPlayback>()
              ? locator.get<AudioPlayback>()
              : null,
        );
        await service.start();
        await sync();
        final StartTimer start = StartTimer(repository, ids, clock, sync);
        final RemoveTimer remove = RemoveTimer(repository, scheduler, sync);
        locator
          ..registerSingleton<KitchenTimerDependencies>(
            KitchenTimerDependencies(
              service: service,
              wallClock: wallClock,
              start: start,
              startSaved: StartSavedTime(start),
              pause: PauseTimer(repository, clock, sync),
              resume: ResumeTimer(repository, clock, sync),
              addMinute: AddMinute(repository, clock, sync),
              remove: remove,
              removeFinished: RemoveFinishedTimers(repository, clock, remove),
              restore: RestoreTimer(repository, sync),
              editSaved: EditSavedTime(repository),
              deleteSaved: DeleteSavedTime(repository),
            ),
            dispose: (KitchenTimerDependencies dependencies) =>
                dependencies.service.dispose(),
          )
          ..registerSingleton<ActiveTimersQuery>(service);
        _localization.languageCode.addListener(_onLanguageChanged);
        _timeFormatSubscription = TimeFormatCoordinator.instance.changes.listen(
          (TimeFormatter formatter) => _onLanguageChanged(),
        );
        final Duration? every = _tickEvery;
        if (every != null) {
          _ticker = Timer.periodic(every, (Timer timer) => service.tick());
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
  Stream<List<AmbientStatus>> watchStatuses() =>
      _replayMapped(KitchenAmbient.statuses);

  @override
  Stream<List<AmbientAlert>> watchAlerts() => _replayMapped(
    (KitchenSnapshot snapshot) =>
        KitchenAmbient.alerts(snapshot, _dependencies.wallClock),
  );

  @override
  Future<void> onAction(String alertId, String actionId) async {
    if (alertId != KitchenAmbientIds.finished) {
      return;
    }
    final KitchenTimerDependencies dependencies = _dependencies;
    final List<KitchenTimer> finished = dependencies.service.current.finished;
    switch (actionId) {
      case KitchenAmbientIds.addMinute when finished.isNotEmpty:
        await dependencies.addMinute(finished.first.id);
      case KitchenAmbientIds.stop when finished.isNotEmpty:
        await dependencies.remove(finished.first.id);
      case KitchenAmbientIds.stopAll:
        await dependencies.removeFinished();
    }
  }

  /// Emite lo de ahora al suscribirse y de nuevo con cada cambio de la cocina
  /// o del idioma, sin repetir una lista igual a la anterior (cada tic sin
  /// temporizadores en marcha daría la misma).
  Stream<List<T>> _replayMapped<T>(
    List<T> Function(KitchenSnapshot snapshot) map,
  ) {
    final KitchenTimerService service = _dependencies.service;
    final List<StreamSubscription<Object?>> subscriptions =
        <StreamSubscription<Object?>>[];
    List<T>? last;
    late final StreamController<List<T>> controller;
    void emit(KitchenSnapshot snapshot, {bool force = false}) {
      final List<T> next = map(snapshot);
      final List<T>? previous = last;
      if (!force && previous != null && previous.length == next.length) {
        bool same = true;
        for (int index = 0; index < next.length && same; index++) {
          same = previous[index] == next[index];
        }
        if (same) {
          return;
        }
      }
      last = next;
      controller.add(next);
    }

    controller = StreamController<List<T>>(
      onListen: () {
        emit(service.current);
        subscriptions
          ..add(service.changes.listen(emit))
          ..add(
            _languageChanges.stream.listen(
              (void _) => emit(service.current, force: true),
            ),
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
      path: KitchenRoutes.base,
      builder: (BuildContext context, GoRouterState state) =>
          BlocProvider<KitchenCubit>(
            create: (BuildContext context) => KitchenCubit(_dependencies),
            child: KitchenScreen(
              wallClock: _dependencies.wallClock,
              onCreate: () => context.push(KitchenRoutes.create),
              onEditSaved: (String id) =>
                  context.push(KitchenRoutes.editSavedOf(id)),
              onShowAllSaved: () => context.push<String>(
                KitchenRoutes.saved,
                extra: const SavedTimesRequest(
                  purpose: SavedTimesPurpose.start,
                ),
              ),
            ),
          ),
    ),
    GoRoute(
      path: KitchenRoutes.create,
      builder: (BuildContext context, GoRouterState state) =>
          BlocProvider<NewTimerCubit>(
            create: (BuildContext context) => NewTimerCubit(_dependencies),
            child: NewTimerScreen(
              onClose: () => _leave(context),
              onEditName: (String current) =>
                  context.push<String>(KitchenRoutes.name, extra: current),
              onEditSaved: (String id) =>
                  context.push(KitchenRoutes.editSavedOf(id)),
              onShowAllSaved: (String? selectedId) => context.push<String>(
                KitchenRoutes.saved,
                extra: SavedTimesRequest(
                  purpose: SavedTimesPurpose.choose,
                  selectedId: selectedId,
                ),
              ),
            ),
          ),
    ),
    GoRoute(
      path: KitchenRoutes.saved,
      builder: (BuildContext context, GoRouterState state) {
        final Object? extra = state.extra;
        final SavedTimesRequest request = extra is SavedTimesRequest
            ? extra
            : const SavedTimesRequest(purpose: SavedTimesPurpose.start);
        return BlocProvider<KitchenCubit>(
          create: (BuildContext context) => KitchenCubit(_dependencies),
          child: SavedTimesScreen(
            purpose: request.purpose,
            selectedId: request.selectedId,
            onChoose: (String id) => context.pop(id),
            onEditSaved: (String id) =>
                context.push(KitchenRoutes.editSavedOf(id)),
            onClose: () => _leave(context),
          ),
        );
      },
    ),
    GoRoute(
      path: KitchenRoutes.editSaved,
      builder: (BuildContext context, GoRouterState state) =>
          BlocProvider<EditSavedTimeCubit>(
            create: (BuildContext context) => EditSavedTimeCubit(
              _dependencies,
              state.pathParameters['id'] ?? '',
            ),
            child: EditSavedTimeScreen(
              onClose: () => _leave(context),
              onEditName: (String current) =>
                  context.push<String>(KitchenRoutes.name, extra: current),
            ),
          ),
    ),
    GoRoute(
      path: KitchenRoutes.name,
      builder: (BuildContext context, GoRouterState state) => TimerNameScreen(
        initialName: state.extra is String ? state.extra! as String : '',
        onDone: (String? name) => context.pop(name),
      ),
    ),
    GoRoute(
      path: KitchenRoutes.finished,
      builder: (BuildContext context, GoRouterState state) =>
          BlocProvider<KitchenCubit>(
            create: (BuildContext context) => KitchenCubit(_dependencies),
            child: FinishedScreen(
              wallClock: _dependencies.wallClock,
              onClose: () => _leave(context),
            ),
          ),
    ),
  ];

  /// Vuelve atrás o, si es la primera pantalla, al inicio de la app.
  static void _leave(BuildContext context) {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/');
    }
  }

  @override
  Future<void> dispose() async {
    _ticker?.cancel();
    _ticker = null;
    _localization.languageCode.removeListener(_onLanguageChanged);
    unawaited(_timeFormatSubscription?.cancel());
    _timeFormatSubscription = null;
    if (_locator.hasScope(pluginId)) {
      await _locator.dropScope(pluginId);
    }
  }
}
