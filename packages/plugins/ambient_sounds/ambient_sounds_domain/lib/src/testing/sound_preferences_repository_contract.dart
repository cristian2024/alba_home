import 'package:test/test.dart';

import '../sleep_timer.dart';
import '../sound_preferences.dart';
import '../sound_preferences_repository.dart';
import '../sound_volume.dart';

/// Tests de contrato de [SoundPreferencesRepository]. Toda implementación
/// debe pasarlos.
///
/// - [create] devuelve un repositorio vacío.
/// - [dispose], si se da, lo libera al terminar.
void soundPreferencesRepositoryContract(
  String implementation, {
  required Future<SoundPreferencesRepository> Function() create,
  Future<void> Function(SoundPreferencesRepository repository)? dispose,
}) {
  group('SoundPreferencesRepository ($implementation)', () {
    late SoundPreferencesRepository repository;
    final SoundPreferences custom = SoundPreferences(
      lastSoundId: 'rain',
      volume: SoundVolume(70),
      timer: SleepTimerOption.hour1,
    );

    setUp(() async => repository = await create());
    tearDown(() async => dispose?.call(repository));

    test('vacío da las de Penpot, sin último sonido', () async {
      expect(await repository.get(), SoundPreferences());
    });

    test('guarda y sustituye las preferencias', () async {
      await repository.save(custom);
      expect(await repository.get(), custom);

      final SoundPreferences other = custom.copyWith(lastSoundId: 'waves', volume: SoundVolume(10));
      await repository.save(other);
      expect(await repository.get(), other);
    });

    test('guarda cada opción de apagado, «No apagar» incluido', () async {
      for (final SleepTimerOption timer in SleepTimerOption.values) {
        await repository.save(custom.copyWith(timer: timer));
        expect((await repository.get()).timer, timer);
      }
    });

    test('guarda sin último sonido', () async {
      final SoundPreferences withoutSound = SoundPreferences(volume: SoundVolume(100));
      await repository.save(withoutSound);
      expect(await repository.get(), withoutSound);
    });
  });
}
