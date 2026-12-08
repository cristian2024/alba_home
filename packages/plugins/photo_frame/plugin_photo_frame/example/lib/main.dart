import 'dart:async';
import 'dart:io';

import 'package:core_di/core_di.dart';
import 'package:core_photo_source/core_photo_source.dart';
import 'package:core_ui/core_ui.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:photo_frame_contract/photo_frame_contract.dart';
import 'package:photo_frame_domain/photo_frame_domain.dart';
import 'package:photo_frame_domain/testing.dart';
import 'package:photo_source_local_folder/photo_source_local_folder.dart';
import 'package:plugin_photo_frame/plugin_photo_frame.dart';

/// Ejemplo del plugin de fotos: lee la carpeta Alba/Fotos de verdad
/// (`photo_source_local_folder`, con su permiso) y guarda los ajustes en
/// memoria. Abajo, día o noche y la foto que pondría el reloj de fondo.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  registerDesignSystemLicenses();
  final ExampleWorld world = ExampleWorld();
  await world.start();
  runApp(PhotoFrameExampleApp(world: world));
}

/// Todo lo que el ejemplo pone en el `ServiceLocator`.
class ExampleWorld {
  /// [source]: la fuente de fotos; sin ella, la carpeta Alba/Fotos.
  ExampleWorld({PhotoSource? source, Duration? tickEvery = const Duration(seconds: 15)})
      : _source = source,
        _tickEvery = tickEvery;

  final PhotoSource? _source;
  final Duration? _tickEvery;
  final ServiceLocator locator = ServiceLocator.instance;
  final InMemoryPhotoFrameRepository repository = InMemoryPhotoFrameRepository();
  late final PhotoFramePlugin plugin =
      PhotoFramePlugin(locator: locator, tickEvery: _tickEvery, exitRoute: PhotoFrameRoutes.base);

  Future<void> start() async {
    final PhotoSource? source = _source;
    if (source == null) {
      await const PhotoSourceLocalFolderModule().register(locator);
    } else {
      locator.registerSingleton<PhotoSource>(source);
    }
    locator.registerSingleton<PhotoFrameRepository>(repository);
    await plugin.initialize();
  }
}

class PhotoFrameExampleApp extends StatefulWidget {
  const PhotoFrameExampleApp({super.key, required this.world});

  final ExampleWorld world;

  @override
  State<PhotoFrameExampleApp> createState() => _PhotoFrameExampleAppState();
}

class _PhotoFrameExampleAppState extends State<PhotoFrameExampleApp> {
  bool _night = false;

  late final GoRouter _router = GoRouter(
    initialLocation: PhotoFrameRoutes.base,
    routes: widget.world.plugin.routes,
  );

  @override
  void dispose() {
    _router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AppToneScope(
        tone: _night ? AppTone.night : AppTone.surface,
        child: MaterialApp.router(
          title: 'Fotos',
          debugShowCheckedModeBanner: false,
          theme: _night ? AppTheme.night : AppTheme.light,
          localizationsDelegates: LocalizationCoordinator.localizationsDelegates,
          supportedLocales: LocalizationCoordinator.supportedLocales,
          routerConfig: _router,
          builder: (BuildContext context, Widget? child) => AppViewport(
            child: Column(
              children: <Widget>[
                Expanded(child: child ?? const SizedBox.shrink()),
                _ExampleBar(
                  photos: widget.world.locator.get<CurrentPhotoQuery>(),
                  night: _night,
                  onNight: (bool night) => setState(() => _night = night),
                ),
              ],
            ),
          ),
        ),
      );
}

/// Abajo: día o noche y la foto que vería el reloj.
class _ExampleBar extends StatefulWidget {
  const _ExampleBar({required this.photos, required this.night, required this.onNight});

  final CurrentPhotoQuery photos;
  final bool night;
  final ValueChanged<bool> onNight;

  @override
  State<_ExampleBar> createState() => _ExampleBarState();
}

class _ExampleBarState extends State<_ExampleBar> {
  StreamSubscription<CurrentPhoto?>? _subscription;
  CurrentPhoto? _photo;

  @override
  void initState() {
    super.initState();
    _subscription = widget.photos.watchCurrentPhoto().listen((CurrentPhoto? photo) => setState(() => _photo = photo));
  }

  @override
  void dispose() {
    unawaited(_subscription?.cancel());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final AppThemeColors theme = AppThemeColors.of(context);
    final CurrentPhoto? photo = _photo;
    return ColoredBox(
      color: widget.night ? AppNightColors.bg : theme.bgSurfaceSunken,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s800, vertical: AppSpacing.s200),
        child: Row(
          spacing: AppSpacing.s400,
          children: <Widget>[
            AppButton(
              label: widget.night ? 'Día' : 'Noche',
              icon: widget.night ? AppIcons.sun : AppIcons.moon,
              variant: widget.night ? AppButtonVariant.night : AppButtonVariant.secondary,
              size: AppButtonSize.standard,
              onPressed: () => widget.onNight(!widget.night),
            ),
            if (photo != null)
              ClipRRect(
                borderRadius: BorderRadius.circular(AppRadii.small),
                child: Image.file(
                  File(photo.filePath),
                  width: AppSizes.touchLarge,
                  height: AppSizes.touchMin,
                  fit: BoxFit.cover,
                  errorBuilder: (BuildContext context, Object error, StackTrace? stack) => const SizedBox.shrink(),
                ),
              ),
            Expanded(
              child: Text(
                photo == null ? 'El reloj, sin foto' : 'El reloj, sobre ${photo.id}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.body.copyWith(color: widget.night ? AppNightColors.textSecondary : theme.textSecondary),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
