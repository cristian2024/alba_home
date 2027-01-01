import 'dart:async';

import 'package:alarm_contract/alarm_contract.dart';
import 'package:ambient_sounds_domain/ambient_sounds_domain.dart';
import 'package:ambient_sounds_domain/testing.dart';
import 'package:core_audio/core_audio.dart';
import 'package:core_audio/testing.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:core_events/core_events.dart';
import 'package:core_utils/core_utils.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:plugin_ambient_sounds/plugin_ambient_sounds.dart';
import 'package:plugin_ambient_sounds/src/ambient_sounds_dependencies.dart';
import 'package:plugin_ambient_sounds/src/domain/ambient_sounds_service.dart';
import 'package:plugin_ambient_sounds/src/presentation/common/ambient_sounds_cubit.dart';
import 'package:plugin_ambient_sounds/src/presentation/common/sound_look.dart';
import 'package:plugin_ambient_sounds/src/presentation/common/sounds_ambient.dart';
import 'package:plugin_ambient_sounds/src/presentation/common/sounds_format.dart';
import 'package:time_format/testing.dart';

import 'helpers/harness.dart';

void main() {
  group('AmbientSoundsService', () {
    late InMemoryAudioPlayback playback;
    late InMemorySoundPreferencesRepository repository;
    late FixedClock clock;
    late EventBus events;
    late AmbientSoundsService service;

    Future<void> start({
      Set<String> unplayable = const <String>{},
      SoundPreferences? preferences,
    }) async {
      playback = InMemoryAudioPlayback(
        unplayableAssets: <String>{
          for (final String id in unplayable) assetOf(id),
        },
      );
      repository = InMemorySoundPreferencesRepository(preferences: preferences);
      clock = FixedClock(local(23, 15));
      events = EventBus();
      service = AmbientSoundsService(
        playback: playback,
        repository: repository,
        clock: clock,
        events: events,
      );
      await service.start();
    }

    tearDown(() async {
      await service.dispose();
      await events.dispose();
    });

    test('al empezar lee las preferencias y no suena nada', () async {
      await start(
        preferences: SoundPreferences(
          lastSoundId: AmbientSoundCatalog.waves,
          volume: SoundVolume(70),
        ),
      );

      expect(service.current.session, const SoundSession.stopped());
      expect(service.current.preferences.volume, SoundVolume(70));
      expect(service.current.now, local(23, 15));
      expect(service.catalog, AmbientSoundCatalog.standard);
      expect(playback.state.isPlaying, isFalse);
    });

    test(
      'poner un sonido lo reproduce en bucle con el volumen guardado y lo recuerda',
      () async {
        await start();

        await service.play(AmbientSoundCatalog.rain);

        expect(service.current.session.isPlaying, isTrue);
        expect(service.current.session.soundId, AmbientSoundCatalog.rain);
        expect(service.current.session.endsAt, local(23, 45));
        expect(playback.state.track?.asset, assetOf(AmbientSoundCatalog.rain));
        expect(playback.state.volume, 0.4);
        expect(playback.state.loop, isTrue);
        expect(playback.fades.last, AmbientSoundsService.fadeIn);
        expect((await repository.get()).lastSoundId, AmbientSoundCatalog.rain);
      },
    );

    test('un sonido que no está en el catálogo falla', () async {
      await start();

      await service.play('mar');

      expect(service.current.session.status, SoundSessionStatus.failed);
      expect(service.soundOf('mar'), isNull);
    });

    test('un archivo dañado falla y «Reintentar» lo vuelve a probar', () async {
      await start(unplayable: <String>{AmbientSoundCatalog.rain});

      await service.play(AmbientSoundCatalog.rain);
      expect(service.current.session.status, SoundSessionStatus.failed);
      expect(service.current.session.soundId, AmbientSoundCatalog.rain);

      final int saves = repository.saves;
      await service.retry();
      expect(repository.saves, saves + 1);
      expect(service.current.session.status, SoundSessionStatus.failed);
    });

    test('«Reintentar» sin fallo no hace nada', () async {
      await start();

      await service.retry();

      expect(service.current.session, const SoundSession.stopped());
      expect(repository.saves, 0);
    });

    test(
      'pausar baja y para; seguir vuelve con lo que le quedaba al apagado',
      () async {
        await start();
        await service.play(AmbientSoundCatalog.rain);
        clock.advance(const Duration(minutes: 10));

        await service.togglePause();
        expect(service.current.session.status, SoundSessionStatus.paused);
        expect(service.current.session.remaining, const Duration(minutes: 20));
        expect(playback.state.isPlaying, isFalse);
        expect(playback.fades.last, AmbientSoundsService.fadeOut);

        clock.advance(const Duration(hours: 1));
        await service.togglePause();
        expect(service.current.session.isPlaying, isTrue);
        expect(
          service.current.session.endsAt,
          local(23, 25).add(const Duration(hours: 1, minutes: 20)),
        );
        expect(playback.state.isPlaying, isTrue);
      },
    );

    test('pausar sin nada sonando o con fallo no hace nada', () async {
      await start(unplayable: <String>{AmbientSoundCatalog.rain});

      await service.togglePause();
      expect(service.current.session, const SoundSession.stopped());

      await service.play(AmbientSoundCatalog.rain);
      await service.togglePause();
      expect(service.current.session.status, SoundSessionStatus.failed);
    });

    test('parar para el sonido; parado no hace nada', () async {
      await start();
      await service.play(AmbientSoundCatalog.rain);

      await service.stop();
      expect(service.current.session, const SoundSession.stopped());
      expect(playback.state.isPlaying, isFalse);

      final int fades = playback.fades.length;
      await service.stop();
      expect(playback.fades.length, fades);
    });

    test(
      'el volumen sube y baja de 10 en 10, se guarda y cambia lo que suena',
      () async {
        await start();
        await service.play(AmbientSoundCatalog.rain);

        await service.changeVolume(up: true);
        expect(service.current.preferences.volume, SoundVolume(50));
        expect(playback.state.volume, 0.5);
        expect((await repository.get()).volume, SoundVolume(50));

        await service.changeVolume(up: false);
        await service.changeVolume(up: false);
        expect(playback.state.volume, 0.3);
      },
    );

    test('en el límite el volumen no cambia', () async {
      await start(preferences: SoundPreferences(volume: SoundVolume(100)));
      final int saves = repository.saves;

      await service.changeVolume(up: true);

      expect(service.current.preferences.volume, SoundVolume(100));
      expect(repository.saves, saves);
    });

    test('sin sonido, el volumen solo se guarda', () async {
      await start();

      await service.changeVolume(up: true);

      expect((await repository.get()).volume, SoundVolume(50));
      expect(playback.state.volume, 1);
    });

    test('el apagado cuenta desde ahora y se guarda', () async {
      await start();
      await service.play(AmbientSoundCatalog.rain);
      clock.advance(const Duration(minutes: 5));

      await service.setTimer(SleepTimerOption.hour1);

      expect(
        service.current.session.endsAt,
        local(23, 20).add(const Duration(hours: 1)),
      );
      expect((await repository.get()).timer, SleepTimerOption.hour1);
    });

    test('en el último minuto baja poco a poco y a la hora para', () async {
      await start();
      await service.play(AmbientSoundCatalog.rain);

      clock.advance(const Duration(minutes: 28));
      await service.tick();
      expect(service.current.session.isPlaying, isTrue);
      expect(playback.state.isPlaying, isTrue);

      clock.advance(const Duration(minutes: 1, seconds: 30));
      await service.tick();
      expect(playback.fades.last, const Duration(seconds: 30));
      expect(service.current.session, const SoundSession.stopped());
      expect(playback.state.isPlaying, isFalse);
    });

    test('sin apagado no para nunca', () async {
      await start(preferences: SoundPreferences(timer: SleepTimerOption.never));
      await service.play(AmbientSoundCatalog.rain);

      clock.advance(const Duration(hours: 9));
      await service.tick();

      expect(service.current.session.isPlaying, isTrue);
    });

    test('el tick emite aunque nada cambie, para lo que falta', () async {
      await start();
      final Future<AmbientSoundsSnapshot> next = service.changes.first;

      await service.tick();

      expect((await next).now, local(23, 15));
    });

    test('cambiar el apagado mientras baja vuelve a subir el sonido', () async {
      await start();
      // Que el reproductor tarde en bajar, para cambiar el apagado a media
      // bajada.
      final Completer<void> stopping = Completer<void>();
      final _SlowStopPlayback slow = _SlowStopPlayback(stopping.future);
      final AmbientSoundsService slowService = AmbientSoundsService(
        playback: slow,
        repository: repository,
        clock: clock,
      );
      await slowService.start();
      await slowService.play(AmbientSoundCatalog.rain);
      clock.advance(const Duration(minutes: 29, seconds: 30));

      final Future<void> ticking = slowService.tick();
      await slowService.changeVolume(up: true);
      expect(slow.volumes, isEmpty);
      await slowService.setTimer(SleepTimerOption.minutes15);
      stopping.complete();
      await ticking;

      expect(slowService.current.session.isPlaying, isTrue);
      expect(slow.plays, 2);
      await slowService.dispose();
    });

    test('cuando suena una alarma el sonido se para', () async {
      await start();
      await service.play(AmbientSoundCatalog.rain);

      events.publish(
        AlarmRang(alarmId: 'a1', label: '', rangAt: local(23, 20)),
      );
      await pumpEventQueue();

      expect(service.current.session, const SoundSession.stopped());
    });
  });

  group('SoundsFormat', () {
    test('la hora local sin cero delante', () {
      expect(SoundsFormat.clock(local(23, 45), bogota), 'las 23:45');
      expect(SoundsFormat.clock(local(6, 5), bogota), 'las 6:05');
    });

    test('lo que falta, redondeado al minuto hacia arriba', () {
      expect(
        SoundsFormat.left(const Duration(minutes: 27, seconds: 10)),
        '28 min',
      );
      expect(SoundsFormat.left(const Duration(hours: 2)), '2 h');
      expect(SoundsFormat.left(const Duration(hours: 1, minutes: 5)), '1 h 05');
    });

    test('las seis opciones del apagado', () {
      expect(
        <String>[
          for (final SleepTimerOption option in SleepTimerOption.values)
            SoundsFormat.option(option),
        ],
        <String>[
          '15 min',
          '30 min',
          '45 min',
          '1 hora',
          '2 horas',
          'No apagar',
        ],
      );
    });
  });

  test('cada sonido del catálogo da su pista de audio', () {
    const AmbientSound rain = AmbientSound(id: 'rain', asset: 'a.ogg');

    expect(rain.track.id, 'rain');
    expect(rain.track.asset, 'a.ogg');
    expect(rain, isNot(const AmbientSound(id: 'rain', asset: 'b.ogg')));
  });

  group('SoundLook', () {
    test('cada sonido tiene icono, nombre y detalle', () {
      expect(
        <AppIconData>[
          for (final AmbientSound sound in AmbientSoundCatalog.standard)
            SoundLook.icon(sound.id),
        ],
        <AppIconData>[
          AppIcons.rain,
          AppIcons.waves,
          AppIcons.fan,
          AppIcons.noise,
          AppIcons.wind,
          AppIcons.flame,
          AppIcons.storm,
          AppIcons.sprout,
        ],
      );
      expect(
        <String>[
          for (final AmbientSound sound in AmbientSoundCatalog.standard)
            SoundLook.name(sound.id),
        ],
        <String>[
          'Lluvia',
          'Olas',
          'Ventilador',
          'Ruido marrón',
          'Viento',
          'Chimenea',
          'Tormenta',
          'Grillos',
        ],
      );
      expect(SoundLook.detail(AmbientSoundCatalog.crickets), 'Noche de verano');
    });

    test('un sonido desconocido usa su id y el icono de volumen', () {
      expect(SoundLook.icon('mar'), AppIcons.volume);
      expect(SoundLook.name('mar'), 'mar');
      expect(SoundLook.name(null), '');
      expect(SoundLook.detail('mar'), '');
    });
  });

  group('SoundsAmbient (04.4n)', () {
    AmbientSoundsSnapshot snapshot(SoundSession session, {DateTime? now}) =>
        AmbientSoundsSnapshot(
          session: session,
          preferences: SoundPreferences(),
          now: now ?? local(23, 17),
        );

    test('parado, sin bloque', () {
      expect(
        SoundsAmbient.statuses(snapshot(const SoundSession.stopped()), bogota),
        isEmpty,
      );
    });

    test('sonando, lo que falta y el sonido, a la izquierda de la alarma', () {
      final SoundSession session = const SoundSession.stopped().start(
        AmbientSoundCatalog.rain,
        SleepTimerOption.minutes30,
        local(23, 15),
      );

      final AmbientStatus status = SoundsAmbient.statuses(
        snapshot(session),
        bogota,
      ).single;

      expect(status.label, '28 min');
      expect(status.detail, 'Lluvia');
      expect(status.semanticLabel, 'Lluvia: se apaga en 28 min');
      expect(status.priority, lessThan(11));
      expect(status.route, AmbientSoundsRoutes.base);
      expect(status.icon, AppIcons.rain.iconData);
    });

    test('sin apagado, el sonido y «Sonando»', () {
      final SoundSession session = const SoundSession.stopped().start(
        AmbientSoundCatalog.waves,
        SleepTimerOption.never,
        local(23, 15),
      );

      final AmbientStatus status = SoundsAmbient.statuses(
        snapshot(session),
        bogota,
      ).single;

      expect(status.label, 'Olas');
      expect(status.detail, 'Sonando');
      expect(status.semanticLabel, 'Olas sonando');
    });
  });

  group('AmbientSoundsPlugin', () {
    late Harness harness;

    tearDown(() => harness.dispose());

    test('se presenta como Sonidos con su ruta de entrada', () async {
      harness = Harness();
      await harness.start();
      final AmbientSoundsPlugin plugin = harness.plugin;

      expect(plugin.id, 'ambient_sounds');
      expect(plugin.nameKey, 'sounds.name');
      expect(plugin.descriptionKey, 'sounds.description');
      expect(plugin.icon, AppIcons.waves.iconData);
      expect(plugin.version, '0.1.2');
      expect(plugin.entryRoute, AmbientSoundsRoutes.base);
      expect(await plugin.isAvailable(), isTrue);
      expect(harness.localization.translate('sounds.name'), 'Sonidos');
      expect(
        harness.localization.translate('sounds.catalog'),
        'sounds.catalog',
      );
    });

    test(
      'el bloque sale al poner un sonido, se va al parar y vuelve con el idioma',
      () async {
        harness = Harness();
        await harness.start();
        final AmbientSoundsService service = harness.locator
            .get<AmbientSoundsDependencies>()
            .service;
        final List<List<AmbientStatus>> seen = <List<AmbientStatus>>[];
        final StreamSubscription<List<AmbientStatus>> subscription = harness
            .plugin
            .watchStatuses()
            .listen(seen.add);
        await pumpEventQueue();
        expect(seen.single, isEmpty);

        await service.play(AmbientSoundCatalog.rain);
        await pumpEventQueue();
        expect(seen.last.single.label, '30 min');

        harness.localization.setLanguage('en');
        await pumpEventQueue();
        expect(seen.last.single.detail, 'Rain');
        harness.localization.setLanguage('es');

        await service.stop();
        await pumpEventQueue();
        expect(seen.last, isEmpty);
        await subscription.cancel();
      },
    );

    test('comprueba el apagado cada pocos segundos', () async {
      harness = Harness();
      final AmbientSoundsPlugin plugin = AmbientSoundsPlugin(
        locator: harness.locator,
        localization: harness.localization,
        tickEvery: const Duration(milliseconds: 5),
      );
      harness.locator
        ..registerSingleton<AudioPlayback>(harness.playback)
        ..registerSingleton<SoundPreferencesRepository>(harness.repository);
      await plugin.initialize();
      final AmbientSoundsService service = harness.locator
          .get<AmbientSoundsDependencies>()
          .service;

      final AmbientSoundsSnapshot snapshot = await service.changes.first;

      expect(snapshot.session, const SoundSession.stopped());
      await plugin.dispose();
    });

    test('dispose sin initialize no falla', () async {
      harness = Harness();

      await harness.plugin.dispose();
      await AmbientSoundsPlugin(locator: harness.locator).dispose();
    });

    test('acepta textos que sustituyen a los suyos', () async {
      harness = Harness();
      await harness.start();

      harness.localization.overrideTranslations(
        'ambient_sounds',
        'es',
        <String, Object?>{
          'sounds': <String, Object?>{'title': 'Para dormir'},
        },
      );

      expect(harness.localization.translate('sounds.title'), 'Para dormir');
      harness.localization.overrideTranslations(
        'ambient_sounds',
        'es',
        <String, Object?>{
          'sounds': <String, Object?>{'title': 'Sonidos'},
        },
      );
    });
  });

  test('el cubit deja de escuchar al cerrarse', () async {
    final Harness harness = Harness();
    await harness.start();
    final AmbientSoundsCubit cubit = AmbientSoundsCubit(
      harness.locator.get<AmbientSoundsDependencies>().service,
    );

    await cubit.close();
    cubit.play(AmbientSoundCatalog.rain);
    await pumpEventQueue();

    expect(cubit.state.session, const SoundSession.stopped());
    await harness.dispose();
  });

  test('con 12 horas, las frases dicen «la 1:30 p. m.»', () {
    final DateTime lunch = bogota.localToUtc(2026, 11, 18, 13, 30);
    expect(SoundsFormat.clock(lunch, bogota), 'las 13:30');
    useHours12();
    expect(SoundsFormat.clock(lunch, bogota), 'la 1:30\u00A0p. m.');
  });
}

/// Un reproductor cuyo `stop` tarda hasta que se completa [_stopped].
class _SlowStopPlayback implements AudioPlayback {
  _SlowStopPlayback(this._stopped);

  final Future<void> _stopped;
  final List<double> volumes = <double>[];
  int plays = 0;

  @override
  PlaybackState get state => PlaybackState.idle;

  @override
  Stream<PlaybackState> watchState() => const Stream<PlaybackState>.empty();

  @override
  Future<void> play(
    AudioTrack track, {
    double volume = 1,
    bool loop = true,
    Duration fadeIn = Duration.zero,
  }) async => plays++;

  @override
  Future<void> setVolume(
    double volume, {
    Duration fade = Duration.zero,
  }) async => volumes.add(volume);

  @override
  Future<void> stop({Duration fadeOut = Duration.zero}) => _stopped;

  @override
  Future<void> dispose() async {}
}
