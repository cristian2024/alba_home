import 'package:ambient_sounds_domain/ambient_sounds_domain.dart';
import 'package:ambient_sounds_domain/testing.dart';
import 'package:test/test.dart';

/// 23:15 en Bogotá.
final DateTime t0 = DateTime.utc(2026, 11, 19, 4, 15);

void main() {
  soundPreferencesRepositoryContract(
    'InMemorySoundPreferencesRepository',
    create: () async => InMemorySoundPreferencesRepository(),
  );

  group('InMemorySoundPreferencesRepository', () {
    test('empieza con las dadas y cuenta lo guardado', () async {
      final SoundPreferences preferences = SoundPreferences(lastSoundId: 'fan');
      final InMemorySoundPreferencesRepository repository =
          InMemorySoundPreferencesRepository(preferences: preferences);

      expect(await repository.get(), preferences);
      await repository.save(SoundPreferences());
      expect(repository.saves, 1);
    });
  });

  group('SoundVolume', () {
    test('por defecto el 40 % de Penpot y valida el rango y el paso', () {
      final SoundVolume volume = SoundVolume.standard();

      expect(volume.percent, 40);
      expect(volume.level, 0.4);
      expect(() => SoundVolume(0), throwsArgumentError);
      expect(() => SoundVolume(110), throwsArgumentError);
      expect(() => SoundVolume(45), throwsArgumentError);
      expect(volume.toString(), contains('40'));
    });

    test('sube y baja de 10 en 10 sin salirse', () {
      expect(SoundVolume(40).increased(), SoundVolume(50));
      expect(SoundVolume(40).decreased(), SoundVolume(30));
      expect(SoundVolume(10).canDecrease, isFalse);
      expect(SoundVolume(10).decreased(), SoundVolume(10));
      expect(SoundVolume(100).canIncrease, isFalse);
      expect(SoundVolume(100).increased(), SoundVolume(100));
    });
  });

  group('SleepTimer', () {
    test('las seis opciones de 04.3, con 30 min por defecto', () {
      expect(SleepTimerOption.values.map((SleepTimerOption option) => option.duration), <Duration?>[
        const Duration(minutes: 15),
        const Duration(minutes: 30),
        const Duration(minutes: 45),
        const Duration(hours: 1),
        const Duration(hours: 2),
        null,
      ]);
      expect(SleepTimerOption.standard, SleepTimerOption.minutes30);
    });

    test('la hora de apagado, en UTC', () {
      expect(SleepTimer.endsAt(SleepTimerOption.minutes30, t0), t0.add(const Duration(minutes: 30)));
      expect(SleepTimer.endsAt(SleepTimerOption.minutes30, t0.toLocal()), isA<DateTime>().having((DateTime d) => d.isUtc, 'utc', isTrue));
      expect(SleepTimer.endsAt(SleepTimerOption.never, t0), isNull);
    });

    test('el último minuto baja poco a poco', () {
      final DateTime end = t0.add(const Duration(minutes: 30));

      expect(SleepTimer.volumeFactor(endsAt: null, now: t0), 1);
      expect(SleepTimer.volumeFactor(endsAt: end, now: t0), 1);
      expect(SleepTimer.volumeFactor(endsAt: end, now: end.subtract(const Duration(minutes: 1))), 1);
      expect(SleepTimer.volumeFactor(endsAt: end, now: end.subtract(const Duration(seconds: 30))), 0.5);
      expect(SleepTimer.volumeFactor(endsAt: end, now: end), 0);
      expect(SleepTimer.volumeFactor(endsAt: end, now: end.add(const Duration(seconds: 5))), 0);
    });
  });

  group('SoundPreferences', () {
    test('por defecto sin sonido, al 40 % y 30 min', () {
      final SoundPreferences preferences = SoundPreferences();

      expect(preferences.lastSoundId, isNull);
      expect(preferences.volume, SoundVolume(40));
      expect(preferences.timer, SleepTimerOption.minutes30);
      expect(preferences.copyWith(), preferences);
      expect(
        preferences.copyWith(lastSoundId: 'rain', volume: SoundVolume(60), timer: SleepTimerOption.never),
        SoundPreferences(lastSoundId: 'rain', volume: SoundVolume(60), timer: SleepTimerOption.never),
      );
      expect(preferences.toString(), contains('minutes30'));
    });
  });

  group('SoundSession', () {
    const SoundSession stopped = SoundSession.stopped();
    final SoundSession rain = stopped.start('rain', SleepTimerOption.minutes30, t0);

    test('parada no suena, no se apaga y no pausa', () {
      expect(stopped.status, SoundSessionStatus.stopped);
      expect(stopped.soundId, isNull);
      expect(stopped.isPlaying, isFalse);
      expect(stopped.remainingAt(t0), isNull);
      expect(stopped.isExpiredAt(t0), isFalse);
      expect(stopped.volumeFactorAt(t0), 1);
      expect(stopped.pause(t0), stopped);
      expect(stopped.resume(t0), stopped);
      expect(stopped.withTimer(SleepTimerOption.hour1, t0), stopped);
      expect(stopped.toString(), contains('stopped'));
    });

    test('empieza con su hora de apagado', () {
      expect(rain.status, SoundSessionStatus.playing);
      expect(rain.soundId, 'rain');
      expect(rain.endsAt, t0.add(const Duration(minutes: 30)));
      expect(rain.remainingAt(t0.add(const Duration(minutes: 2))), const Duration(minutes: 28));
      expect(rain.remainingAt(t0.add(const Duration(hours: 1))), Duration.zero);
      expect(rain.resume(t0), rain);
    });

    test('sin apagado no caduca ni baja', () {
      final SoundSession forever = stopped.start('fan', SleepTimerOption.never, t0);

      expect(forever.endsAt, isNull);
      expect(forever.remainingAt(t0), isNull);
      expect(forever.isExpiredAt(t0.add(const Duration(days: 1))), isFalse);
      expect(forever.volumeFactorAt(t0.add(const Duration(days: 1))), 1);
    });

    test('caduca a su hora y baja en el último minuto', () {
      final DateTime end = rain.endsAt!;

      expect(rain.isExpiredAt(end.subtract(const Duration(seconds: 1))), isFalse);
      expect(rain.isExpiredAt(end), isTrue);
      expect(rain.volumeFactorAt(end.subtract(const Duration(seconds: 15))), 0.25);
    });

    test('la pausa guarda lo que quedaba y al seguir lo recupera', () {
      final SoundSession paused = rain.pause(t0.add(const Duration(minutes: 10)));

      expect(paused.status, SoundSessionStatus.paused);
      expect(paused.remaining, const Duration(minutes: 20));
      expect(paused.remainingAt(t0), const Duration(minutes: 20));
      expect(paused.isExpiredAt(t0.add(const Duration(hours: 5))), isFalse);
      expect(paused.volumeFactorAt(t0), 1);
      expect(paused.pause(t0), paused);

      final DateTime later = t0.add(const Duration(hours: 1));
      final SoundSession resumed = paused.resume(later);
      expect(resumed.status, SoundSessionStatus.playing);
      expect(resumed.endsAt, later.add(const Duration(minutes: 20)));
    });

    test('en pausa sin apagado sigue sin apagado', () {
      final SoundSession paused = stopped.start('fan', SleepTimerOption.never, t0).pause(t0);

      expect(paused.remaining, isNull);
      expect(paused.resume(t0).endsAt, isNull);
    });

    test('cambiar el apagado cuenta desde ahora', () {
      final DateTime now = t0.add(const Duration(minutes: 5));

      expect(rain.withTimer(SleepTimerOption.hour1, now).endsAt, now.add(const Duration(hours: 1)));
      expect(rain.withTimer(SleepTimerOption.never, now).endsAt, isNull);
      expect(rain.pause(now).withTimer(SleepTimerOption.minutes15, now).remaining, const Duration(minutes: 15));
    });

    test('el fallo guarda el sonido y no hace nada más', () {
      final SoundSession failed = rain.fail('rain');

      expect(failed.status, SoundSessionStatus.failed);
      expect(failed.soundId, 'rain');
      expect(failed.remainingAt(t0), isNull);
      expect(failed.withTimer(SleepTimerOption.hour1, t0), failed);
      expect(failed.stop(), stopped);
    });
  });
}
