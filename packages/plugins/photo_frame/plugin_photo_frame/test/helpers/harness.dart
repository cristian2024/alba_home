import 'dart:async';

import 'package:core_di/core_di.dart';
import 'package:core_photo_source/core_photo_source.dart';
import 'package:core_photo_source/testing.dart';
import 'package:core_ui/core_ui.dart';
import 'package:core_utils/core_utils.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:photo_frame_domain/photo_frame_domain.dart';
import 'package:photo_frame_domain/testing.dart';
import 'package:plugin_photo_frame/plugin_photo_frame.dart';

/// 18 de noviembre de 2026 a las 12:00 UTC.
final DateTime noon = DateTime.utc(2026, 11, 18, 12);

/// El plugin con dobles en memoria, como lo compondría una app. Con
/// [photos], la carpeta trae esas fotos (fechadas un día distinto cada una).
class Harness {
  Harness({
    List<String> photos = const <String>[],
    PhotoAccess access = PhotoAccess.granted,
    PhotoFrameSettings? settings,
    SlideshowProgress? progress,
    this.withFolder = true,
  })  : source = InMemoryPhotoSource(access: access),
        repository = InMemoryPhotoFrameRepository(settings: settings, progress: progress) {
    for (int i = 0; i < photos.length; i++) {
      source.put(photos[i], DateTime.utc(2026, 11, i + 1));
    }
  }

  final ServiceLocator locator = ServiceLocator();
  final FixedClock clock = FixedClock(noon);
  final InMemoryPhotoSource source;
  final InMemoryPhotoFolder folder = InMemoryPhotoFolder();

  /// Si la app registra `PhotoFolder`.
  final bool withFolder;
  final InMemoryPhotoFrameRepository repository;
  final LocalizationCoordinator localization = LocalizationCoordinator();
  late final PhotoFramePlugin plugin = PhotoFramePlugin(locator: locator, localization: localization, tickEvery: null);

  Future<void> start() async {
    locator
      ..registerSingleton<PhotoSource>(source)
      ..registerSingleton<PhotoFrameRepository>(repository)
      ..registerSingleton<Clock>(clock);
    if (withFolder) {
      locator.registerSingleton<PhotoFolder>(folder);
    }
    await plugin.initialize();
  }

  Future<void> dispose() async {
    await plugin.dispose();
    await locator.reset();
    await source.close();
  }

  /// Monta las rutas del plugin a 891 × 411, empezando en [location]
  /// (encima de la pantalla de inicio, como las abre la app).
  Future<GoRouter> pump(WidgetTester tester, String location, {bool night = false, bool onTop = true}) async {
    tester.view
      ..physicalSize = const Size(AppLayout.screenWidth, AppLayout.screenHeight)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final GoRouter router = GoRouter(
      initialLocation: onTop ? '/' : location,
      routes: <RouteBase>[
        GoRoute(path: '/', builder: (BuildContext context, GoRouterState state) => const Scaffold(body: Text('inicio'))),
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
    if (onTop) {
      // `push` se completa al volver: sin esperarlo.
      unawaited(router.push<void>(location));
      await tester.pumpAndSettle();
    }
    return router;
  }
}
