import 'dart:async';

import 'package:ambient_sounds_domain/ambient_sounds_domain.dart';
import 'package:ambient_sounds_domain/testing.dart';
import 'package:audio_playback_just_audio/audio_playback_just_audio.dart';
import 'package:core_audio/core_audio.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:core_di/core_di.dart';
import 'package:core_ui/core_ui.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:plugin_ambient_sounds/plugin_ambient_sounds.dart';

/// Ejemplo del plugin de sonidos: suenan de verdad (`just_audio`) y las
/// preferencias van en memoria. Arriba se cambia entre día y noche; debajo,
/// el bloque que pondría el reloj mientras suena.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  registerDesignSystemLicenses();
  final ExampleWorld world = ExampleWorld();
  await world.start();
  runApp(AmbientSoundsExampleApp(world: world));
}

/// Todo lo que el ejemplo pone en el `ServiceLocator`.
class ExampleWorld {
  /// [playback]: el reproductor; sin él, el de `just_audio`.
  ExampleWorld({
    AudioPlayback? playback,
    Duration? tickEvery = const Duration(seconds: 5),
  }) : _playback = playback,
       _tickEvery = tickEvery;

  final AudioPlayback? _playback;
  final Duration? _tickEvery;
  final ServiceLocator locator = ServiceLocator.instance;
  final InMemorySoundPreferencesRepository repository =
      InMemorySoundPreferencesRepository();
  late final AmbientSoundsPlugin plugin = AmbientSoundsPlugin(
    locator: locator,
    tickEvery: _tickEvery,
  );

  Future<void> start() async {
    final AudioPlayback? playback = _playback;
    if (playback == null) {
      await const AudioPlaybackModule().register(locator);
    } else {
      locator.registerSingleton<AudioPlayback>(playback);
    }
    locator.registerSingleton<SoundPreferencesRepository>(repository);
    await plugin.initialize();
  }
}

class AmbientSoundsExampleApp extends StatefulWidget {
  const AmbientSoundsExampleApp({super.key, required this.world});

  final ExampleWorld world;

  @override
  State<AmbientSoundsExampleApp> createState() =>
      _AmbientSoundsExampleAppState();
}

class _AmbientSoundsExampleAppState extends State<AmbientSoundsExampleApp> {
  bool _night = false;

  late final GoRouter _router = GoRouter(
    initialLocation: AmbientSoundsRoutes.base,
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
      title: 'Sonidos',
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
              plugin: widget.world.plugin,
              night: _night,
              onNight: (bool night) => setState(() => _night = night),
            ),
          ],
        ),
      ),
    ),
  );
}

/// Abajo: día o noche y el bloque del reloj (04.4n).
class _ExampleBar extends StatefulWidget {
  const _ExampleBar({
    required this.plugin,
    required this.night,
    required this.onNight,
  });

  final AmbientSoundsPlugin plugin;
  final bool night;
  final ValueChanged<bool> onNight;

  @override
  State<_ExampleBar> createState() => _ExampleBarState();
}

class _ExampleBarState extends State<_ExampleBar> {
  StreamSubscription<List<AmbientStatus>>? _subscription;
  List<AmbientStatus> _statuses = const <AmbientStatus>[];

  @override
  void initState() {
    super.initState();
    _subscription = widget.plugin.watchStatuses().listen(
      (List<AmbientStatus> statuses) => setState(() => _statuses = statuses),
    );
  }

  @override
  void dispose() {
    unawaited(_subscription?.cancel());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final AmbientStatus? status = _statuses.firstOrNull;
    final AppTone tone = widget.night ? AppTone.night : AppTone.surface;
    return ColoredBox(
      color: widget.night
          ? AppNightColors.bg
          : AppThemeColors.of(context).bgSurfaceSunken,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.s800,
          vertical: AppSpacing.s200,
        ),
        child: Row(
          spacing: AppSpacing.s400,
          children: <Widget>[
            AppButton(
              label: widget.night ? 'Día' : 'Noche',
              icon: widget.night ? AppIcons.sun : AppIcons.moon,
              variant: widget.night
                  ? AppButtonVariant.night
                  : AppButtonVariant.secondary,
              size: AppButtonSize.standard,
              onPressed: () => widget.onNight(!widget.night),
            ),
            if (status != null)
              SizedBox(
                width: 140,
                child: AppStatusBlock(
                  icon:
                      AppIcons.byCodepoint(status.icon.codePoint) ??
                      AppIcons.volume,
                  value: status.label,
                  label: status.detail ?? '',
                  tone: tone,
                  urgency: AppUrgency.normal,
                  semanticLabel: status.semanticLabel,
                ),
              ),
          ],
        ),
      ),
    );
  }
}
