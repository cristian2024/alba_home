import 'dart:async';

import 'package:core_contracts/core_contracts.dart';
import 'package:core_di/core_di.dart';
import 'package:core_photo_source/core_photo_source.dart';
import 'package:core_ui/core_ui.dart';
import 'package:core_utils/core_utils.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:photo_frame_contract/photo_frame_contract.dart';
import 'package:photo_frame_domain/photo_frame_domain.dart';
import 'package:settings_contract/settings_contract.dart';

import 'domain/photo_frame_service.dart';
import 'i18n/strings.g.dart' as i18n;
import 'photo_frame_dependencies.dart';
import 'presentation/choice/photo_choice_screen.dart';
import 'presentation/common/photo_frame_cubit.dart';
import 'presentation/common/photo_frame_format.dart';
import 'presentation/photo_frame_routes.dart';
import 'presentation/photos/photo_frame_screen.dart';

/// Plugin del marco de fotos.
///
/// Toma del `ServiceLocator` de la app:
/// - `PhotoSource` y `PhotoFrameRepository` (obligatorios), que registran
///   los adaptadores que elige la app.
/// - `Clock` (opcional: si falta usa el del sistema).
/// - `PhotoFolder` (opcional: si falta, las pantallas no ofrecen abrir la
///   carpeta).
///
/// Registra `CurrentPhotoQuery`, la foto que el reloj pone de fondo. Por eso
/// se inicia antes que el reloj. Registra también el resumen de Ajustes
/// (`SettingsSummaryQuery` con el nombre de [PhotoFrameRoutes.base]).
class PhotoFramePlugin extends HomePlugin implements HomePluginEntryRoute, SettingsSummaryQuery {
  PhotoFramePlugin({
    required ServiceLocator locator,
    LocalizationCoordinator? localization,
    Duration? tickEvery = const Duration(seconds: 15),
    this.exitRoute = '/',
  })  : _locator = locator,
        _localization = localization ?? LocalizationCoordinator.instance,
        _tickEvery = tickEvery;

  static const String pluginId = 'photo_frame';

  final ServiceLocator _locator;
  final LocalizationCoordinator _localization;

  /// Adónde se sale de Fotos si no hay pantalla a la que volver.
  final String exitRoute;

  /// Cada cuánto mira si toca la foto siguiente; `null`, nunca (los tests lo
  /// hacen a mano).
  final Duration? _tickEvery;
  Timer? _tickTimer;

  PhotoFrameDependencies get _dependencies => _locator.get<PhotoFrameDependencies>();

  @override
  String get id => pluginId;

  @override
  String get nameKey => 'photos.name';

  @override
  String get descriptionKey => 'photos.description';

  @override
  IconData get icon => AppIcons.images.iconData;

  @override
  String get version => '0.1.1';

  @override
  String get entryRoute => PhotoFrameRoutes.base;

  @override
  Future<bool> isAvailable() async => true;

  /// Registra el idioma y las traducciones del plugin. Es idempotente.
  void registerLocalization() {
    _localization.register(
      pluginId,
      (String code) => i18n.LocaleSettings.setLocaleRawSync(code),
      translate: (String key) {
        final Object? value = i18n.photosStrings[key];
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
        final PhotoFrameService service = PhotoFrameService(
          source: locator.get<PhotoSource>(),
          repository: locator.get<PhotoFrameRepository>(),
          clock: locator.isRegistered<Clock>() ? locator.get<Clock>() : const SystemClock(),
        );
        await service.start();
        locator
          ..registerSingleton<PhotoFrameDependencies>(
            PhotoFrameDependencies(
              service: service,
              folder: locator.isRegistered<PhotoFolder>() ? locator.get<PhotoFolder>() : null,
            ),
            dispose: (PhotoFrameDependencies dependencies) => dependencies.service.dispose(),
          )
          ..registerSingleton<CurrentPhotoQuery>(service)
          ..registerSingleton<SettingsSummaryQuery>(this, instanceName: PhotoFrameRoutes.base);
        final Duration? every = _tickEvery;
        if (every != null) {
          _tickTimer = Timer.periodic(every, (Timer timer) => unawaited(service.tick()));
        }
      },
    );
  }

  /// Las fotos en Ajustes: cuántas hay y cada cuánto cambian. Solo emite
  /// cuando cambia el texto, no con cada foto nueva en pantalla.
  @override
  Stream<SettingsSummary> watchSettingsSummary() {
    final PhotoFrameService service = _dependencies.service;
    StreamSubscription<PhotoFrameSnapshot>? subscription;
    late final StreamController<SettingsSummary> controller;
    controller = StreamController<SettingsSummary>(
      onListen: () {
        controller.add(PhotoFrameFormat.settingsSummary(service.current));
        subscription = service.changes.listen(
          (PhotoFrameSnapshot snapshot) => controller.add(PhotoFrameFormat.settingsSummary(snapshot)),
          onDone: controller.close,
        );
      },
      // No devuelve el futuro de cancel(): `first` lo esperaría y, con el
      // reloj simulado de testWidgets, no se completa.
      onCancel: () {
        unawaited(subscription?.cancel());
      },
    );
    return controller.stream.distinct();
  }

  @override
  List<RouteBase> get routes => <RouteBase>[
        GoRoute(
          path: PhotoFrameRoutes.base,
          builder: (BuildContext context, GoRouterState state) => BlocProvider<PhotoFrameCubit>(
            create: (BuildContext context) => PhotoFrameCubit(_dependencies.service),
            child: PhotoFrameScreen(
              onBack: () => _leave(context, exitRoute),
              onOpenInterval: () => context.push(PhotoFrameRoutes.interval),
              onOpenOrder: () => context.push(PhotoFrameRoutes.order),
              onOpenFolder: _dependencies.folder?.open,
            ),
          ),
        ),
        GoRoute(
          path: PhotoFrameRoutes.interval,
          builder: (BuildContext context, GoRouterState state) => BlocProvider<PhotoFrameCubit>(
            create: (BuildContext context) => PhotoFrameCubit(_dependencies.service),
            child: BlocBuilder<PhotoFrameCubit, PhotoFrameSnapshot>(
              builder: (BuildContext context, PhotoFrameSnapshot snapshot) => PhotoChoiceScreen<PhotoInterval>(
                title: i18n.photosStrings.photos.interval.title,
                options: PhotoInterval.values,
                selected: snapshot.settings.interval,
                labelOf: PhotoFrameFormat.interval,
                onSelected: context.read<PhotoFrameCubit>().setInterval,
                onBack: () => _leave(context, PhotoFrameRoutes.base),
              ),
            ),
          ),
        ),
        GoRoute(
          path: PhotoFrameRoutes.order,
          builder: (BuildContext context, GoRouterState state) => BlocProvider<PhotoFrameCubit>(
            create: (BuildContext context) => PhotoFrameCubit(_dependencies.service),
            child: BlocBuilder<PhotoFrameCubit, PhotoFrameSnapshot>(
              builder: (BuildContext context, PhotoFrameSnapshot snapshot) => PhotoChoiceScreen<PhotoOrder>(
                title: i18n.photosStrings.photos.order.title,
                options: PhotoOrder.values,
                selected: snapshot.settings.order,
                labelOf: PhotoFrameFormat.order,
                onSelected: context.read<PhotoFrameCubit>().setOrder,
                onBack: () => _leave(context, PhotoFrameRoutes.base),
              ),
            ),
          ),
        ),
      ];

  /// Vuelve atrás o, si es la primera pantalla, a [fallback].
  static void _leave(BuildContext context, String fallback) {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(fallback);
    }
  }

  @override
  Future<void> dispose() async {
    _tickTimer?.cancel();
    _tickTimer = null;
    if (_locator.hasScope(pluginId)) {
      await _locator.dropScope(pluginId);
    }
  }
}
