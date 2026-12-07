import 'package:async/async.dart';
import 'package:test/test.dart';

import '../kitchen_timer.dart';
import '../kitchen_timer_repository.dart';
import '../saved_time.dart';

/// Tests de contrato de [KitchenTimerRepository]. Toda implementación debe
/// pasarlos.
///
/// [create] devuelve un repositorio vacío para cada test; [dispose], si se
/// da, lo libera al terminar.
void kitchenTimerRepositoryContract(
  String implementation, {
  required Future<KitchenTimerRepository> Function() create,
  Future<void> Function(KitchenTimerRepository repository)? dispose,
}) {
  group('KitchenTimerRepository ($implementation)', () {
    late KitchenTimerRepository repository;

    final DateTime noon = DateTime.utc(2026, 11, 18, 18, 30);
    final KitchenTimer pasta = KitchenTimer.running(
      id: '6f1c9a52-6d0e-4b8e-9c55-0f8f4a1e2b31',
      name: 'Pasta',
      duration: const Duration(minutes: 10),
      endsAt: noon.add(const Duration(minutes: 8, seconds: 24)),
      createdAt: noon.subtract(const Duration(minutes: 1, seconds: 36)),
    );
    final KitchenTimer eggs = KitchenTimer.paused(
      id: '0c1e7f6e-38a4-4c2a-8c6e-5b1d2f0a9e77',
      name: 'Huevos',
      duration: const Duration(minutes: 7, seconds: 30),
      pausedRemaining: const Duration(minutes: 3, seconds: 10, milliseconds: 250),
      createdAt: noon.add(const Duration(minutes: 1)),
    );
    final KitchenTimer unnamed = KitchenTimer.running(
      id: 'b8d2a5e4-1f3c-4a7b-9e0d-2c6f8a1b3d55',
      name: '',
      duration: const Duration(seconds: 45),
      endsAt: noon.subtract(const Duration(seconds: 5)),
      createdAt: noon.subtract(const Duration(minutes: 5)),
    );
    final SavedTime rice = SavedTime(
      id: '3a7f1c2e-9b4d-4e6a-8f0c-1d2e3f4a5b6c',
      name: 'Arroz',
      duration: const Duration(minutes: 18),
      lastUsedAt: noon.subtract(const Duration(days: 2)),
    );
    final SavedTime tea = SavedTime(
      id: '9c8b7a6d-5e4f-4a3b-9c2d-1e0f9a8b7c6d',
      name: 'Té',
      duration: const Duration(minutes: 4, seconds: 30),
      lastUsedAt: noon,
    );

    setUp(() async => repository = await create());
    tearDown(() async => dispose?.call(repository));

    test('empieza vacío', () async {
      expect(await repository.getTimers(), isEmpty);
      expect(await repository.getSavedTimes(), isEmpty);
      expect(await repository.watchTimers().first, isEmpty);
      expect(await repository.watchSavedTimes().first, isEmpty);
    });

    test('guarda los temporizadores con todos sus datos y los ordena por creación', () async {
      await repository.saveTimer(eggs);
      await repository.saveTimer(pasta);
      await repository.saveTimer(unnamed);

      final List<KitchenTimer> timers = await repository.getTimers();
      expect(timers, <KitchenTimer>[unnamed, pasta, eggs]);
      expect(timers.first.endsAt!.isUtc, isTrue);
      expect(timers.first.createdAt.isUtc, isTrue);
      expect(await repository.getTimer(eggs.id), eggs);
      expect(await repository.getTimer('desconocido'), isNull);
    });

    test('guardar con el mismo id sustituye: pausa, seguir y añadir', () async {
      await repository.saveTimer(pasta);
      final KitchenTimer paused = pasta.pause(noon);
      await repository.saveTimer(paused);
      expect(await repository.getTimers(), <KitchenTimer>[paused]);

      final KitchenTimer resumed = paused.resume(noon.add(const Duration(minutes: 2))).add(const Duration(minutes: 1), noon);
      await repository.saveTimer(resumed);
      expect(await repository.getTimer(pasta.id), resumed);
    });

    test('borrar quita el temporizador y no falla con un id desconocido', () async {
      await repository.saveTimer(pasta);
      await repository.saveTimer(eggs);

      await repository.deleteTimer(pasta.id);
      await repository.deleteTimer('desconocido');

      expect(await repository.getTimers(), <KitchenTimer>[eggs]);
    });

    test('guarda los tiempos, del más reciente al más antiguo, y sustituye por id', () async {
      await repository.saveSavedTime(rice);
      await repository.saveSavedTime(tea);
      expect(await repository.getSavedTimes(), <SavedTime>[tea, rice]);

      final SavedTime riceAgain = rice.usedFor(const Duration(minutes: 20), noon.add(const Duration(hours: 1)));
      await repository.saveSavedTime(riceAgain);
      final List<SavedTime> saved = await repository.getSavedTimes();
      expect(saved, <SavedTime>[riceAgain, tea]);
      expect(saved.first.lastUsedAt.isUtc, isTrue);
    });

    test('borrar un tiempo guardado lo quita y no falla con un id desconocido', () async {
      await repository.saveSavedTime(rice);
      await repository.saveSavedTime(tea);

      await repository.deleteSavedTime(tea.id);
      await repository.deleteSavedTime('desconocido');

      expect(await repository.getSavedTimes(), <SavedTime>[rice]);
    });

    test('recuerda que ya se pusieron los tiempos de fábrica, aunque no quede ninguno', () async {
      expect(await repository.savedTimesSeeded(), isFalse);
      await repository.markSavedTimesSeeded();
      expect(await repository.savedTimesSeeded(), isTrue);
      expect(await repository.getSavedTimes(), isEmpty);
    });

    test('watchTimers y watchSavedTimes emiten cada cambio', () async {
      final StreamQueue<List<KitchenTimer>> timers = StreamQueue<List<KitchenTimer>>(repository.watchTimers());
      final StreamQueue<List<SavedTime>> saved = StreamQueue<List<SavedTime>>(repository.watchSavedTimes());
      expect(await timers.next, isEmpty);
      expect(await saved.next, isEmpty);

      await repository.saveTimer(pasta);
      await expectLater(timers, emitsThrough(<KitchenTimer>[pasta]));
      final KitchenTimer paused = pasta.pause(noon);
      await repository.saveTimer(paused);
      await expectLater(timers, emitsThrough(<KitchenTimer>[paused]));
      await repository.deleteTimer(pasta.id);
      await expectLater(timers, emitsThrough(isEmpty));
      await repository.saveSavedTime(tea);
      await expectLater(saved, emitsThrough(<SavedTime>[tea]));
      await repository.deleteSavedTime(tea.id);
      await expectLater(saved, emitsThrough(isEmpty));

      await timers.cancel();
      await saved.cancel();
    });
  });
}
