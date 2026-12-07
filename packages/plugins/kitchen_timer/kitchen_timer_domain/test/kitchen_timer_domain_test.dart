import 'package:kitchen_timer_domain/kitchen_timer_domain.dart';
import 'package:kitchen_timer_domain/testing.dart';
import 'package:test/test.dart';

final DateTime noon = DateTime.utc(2026, 11, 18, 18, 30);

KitchenTimer pastaAt(DateTime now) =>
    KitchenTimer.start(id: 'pasta', name: 'Pasta', duration: const Duration(minutes: 10), now: now);

void main() {
  kitchenTimerRepositoryContract(
    'InMemoryKitchenTimerRepository',
    create: () async => InMemoryKitchenTimerRepository(),
    dispose: (KitchenTimerRepository repository) => (repository as InMemoryKitchenTimerRepository).close(),
  );

  group('KitchenTimer', () {
    test('start guarda la hora de fin en UTC, no el tiempo que queda', () {
      final KitchenTimer timer = pastaAt(noon.toLocal());

      expect(timer.endsAt, noon.add(const Duration(minutes: 10)));
      expect(timer.endsAt!.isUtc, isTrue);
      expect(timer.createdAt, noon);
      expect(timer.pausedRemaining, isNull);
      expect(timer.isPaused, isFalse);
    });

    test('en marcha: lo que queda, el progreso y el estado según la hora', () {
      final KitchenTimer timer = pastaAt(noon);
      final DateTime later = noon.add(const Duration(minutes: 1, seconds: 36));

      expect(timer.status(later), KitchenTimerStatus.running);
      expect(timer.remaining(later), const Duration(minutes: 8, seconds: 24));
      expect(timer.progress(later), closeTo(0.16, 0.0001));
      expect(timer.progress(noon), 0);
    });

    test('al llegar a la hora de fin está terminado, con cero y el progreso lleno', () {
      final KitchenTimer timer = pastaAt(noon);
      final DateTime end = noon.add(const Duration(minutes: 10));

      expect(timer.status(end), KitchenTimerStatus.finished);
      expect(timer.remaining(end.add(const Duration(minutes: 3))), Duration.zero);
      expect(timer.progress(end.add(const Duration(minutes: 3))), 1);
    });

    test('sobrevive a un reinicio: con la hora de fin se sabe lo que queda', () {
      final KitchenTimer saved = pastaAt(noon);
      final KitchenTimer reloaded = KitchenTimer.running(
        id: saved.id,
        name: saved.name,
        duration: saved.duration,
        endsAt: saved.endsAt!,
        createdAt: saved.createdAt,
      );

      expect(reloaded, saved);
      expect(reloaded.remaining(noon.add(const Duration(minutes: 4))), const Duration(minutes: 6));
    });

    test('pausa guarda lo que queda y seguir cuenta desde ahí', () {
      final KitchenTimer timer = pastaAt(noon);
      final KitchenTimer paused = timer.pause(noon.add(const Duration(minutes: 6, seconds: 50)));

      expect(paused.isPaused, isTrue);
      expect(paused.endsAt, isNull);
      expect(paused.pausedRemaining, const Duration(minutes: 3, seconds: 10));
      expect(paused.status(noon.add(const Duration(hours: 1))), KitchenTimerStatus.paused);
      expect(paused.remaining(noon.add(const Duration(hours: 1))), const Duration(minutes: 3, seconds: 10));
      expect(paused.progress(noon.add(const Duration(hours: 1))), closeTo(0.6833, 0.0001));

      final DateTime back = noon.add(const Duration(hours: 1));
      final KitchenTimer resumed = paused.resume(back);
      expect(resumed.endsAt, back.add(const Duration(minutes: 3, seconds: 10)));
      expect(resumed.status(back), KitchenTimerStatus.running);
      expect(resumed.createdAt, timer.createdAt);
    });

    test('pausar lo que no está en marcha y seguir lo que no está en pausa no cambia nada', () {
      final KitchenTimer timer = pastaAt(noon);
      final KitchenTimer paused = timer.pause(noon);

      expect(paused.pause(noon), same(paused));
      expect(timer.pause(noon.add(const Duration(minutes: 11))), same(timer));
      expect(timer.resume(noon), same(timer));
    });

    test('+1 min en marcha retrasa la hora de fin y alarga la duración', () {
      final KitchenTimer timer = pastaAt(noon).add(const Duration(minutes: 1), noon.add(const Duration(minutes: 2)));

      expect(timer.endsAt, noon.add(const Duration(minutes: 11)));
      expect(timer.duration, const Duration(minutes: 11));
    });

    test('+1 min en pausa suma a lo que queda', () {
      final KitchenTimer timer = pastaAt(noon).pause(noon.add(const Duration(minutes: 8)));
      final KitchenTimer longer = timer.add(const Duration(minutes: 1), noon);

      expect(longer.pausedRemaining, const Duration(minutes: 3));
      expect(longer.duration, const Duration(minutes: 11));
      expect(longer.isPaused, isTrue);
    });

    test('+1 min terminado vuelve a contar un minuto desde ahora', () {
      final DateTime late = noon.add(const Duration(minutes: 13));
      final KitchenTimer timer = pastaAt(noon).add(const Duration(minutes: 1), late.toLocal());

      expect(timer.endsAt, late.add(const Duration(minutes: 1)));
      expect(timer.status(late), KitchenTimerStatus.running);
      expect(timer.duration, const Duration(minutes: 11));
    });

    test('valida la duración, lo que queda y las fechas en UTC', () {
      expect(
        () => KitchenTimer.start(id: 'x', name: '', duration: Duration.zero, now: noon),
        throwsArgumentError,
      );
      expect(
        () => KitchenTimer.running(
          id: 'x',
          name: '',
          duration: const Duration(minutes: 1),
          endsAt: noon.toLocal(),
          createdAt: noon,
        ),
        throwsArgumentError,
      );
      expect(
        () => KitchenTimer.running(
          id: 'x',
          name: '',
          duration: const Duration(minutes: 1),
          endsAt: noon,
          createdAt: noon.toLocal(),
        ),
        throwsArgumentError,
      );
      expect(
        () => KitchenTimer.paused(
          id: 'x',
          name: '',
          duration: const Duration(minutes: 1),
          pausedRemaining: const Duration(seconds: -1),
          createdAt: noon,
        ),
        throwsArgumentError,
      );
    });

    test('se compara por valor', () {
      expect(pastaAt(noon), pastaAt(noon));
      expect(pastaAt(noon), isNot(pastaAt(noon.add(const Duration(seconds: 1)))));
      expect(pastaAt(noon).toString(), contains('Pasta'));
    });
  });

  group('SavedTime', () {
    SavedTime pasta() =>
        SavedTime(id: 's1', name: 'Pasta', duration: const Duration(minutes: 10), lastUsedAt: noon);

    test('reconoce su nombre sin mayúsculas ni espacios de los extremos', () {
      expect(pasta().isNamed(' pasta '), isTrue);
      expect(pasta().isNamed('Arroz'), isFalse);
    });

    test('usedFor cambia la duración y la última vez, en UTC', () {
      final SavedTime used = pasta().usedFor(const Duration(minutes: 12), noon.add(const Duration(days: 1)).toLocal());

      expect(used.duration, const Duration(minutes: 12));
      expect(used.lastUsedAt, noon.add(const Duration(days: 1)));
      expect(used.lastUsedAt.isUtc, isTrue);
      expect(used.id, 's1');
      expect(used.name, 'Pasta');
    });

    test('edited cambia el nombre y la duración y conserva el id y la última vez', () {
      final SavedTime edited = pasta().edited(name: ' Espagueti ', duration: const Duration(minutes: 9));

      expect(edited.name, 'Espagueti');
      expect(edited.duration, const Duration(minutes: 9));
      expect(edited.id, 's1');
      expect(edited.lastUsedAt, noon);
      expect(() => pasta().edited(name: ' ', duration: const Duration(minutes: 9)), throwsArgumentError);
    });

    test('valida el nombre, la duración y la fecha', () {
      expect(
        () => SavedTime(id: 's', name: '  ', duration: const Duration(minutes: 1), lastUsedAt: noon),
        throwsArgumentError,
      );
      expect(() => SavedTime(id: 's', name: 'Té', duration: Duration.zero, lastUsedAt: noon), throwsArgumentError);
      expect(
        () => SavedTime(id: 's', name: 'Té', duration: const Duration(minutes: 1), lastUsedAt: noon.toLocal()),
        throwsArgumentError,
      );
    });

    test('se compara por valor', () {
      expect(pasta(), pasta());
      expect(pasta().toString(), contains('Pasta'));
    });
  });

  test('el doble en memoria desempata por id con la misma fecha', () async {
    final InMemoryKitchenTimerRepository repository = InMemoryKitchenTimerRepository();
    final KitchenTimer b = KitchenTimer.start(id: 'b', name: '', duration: const Duration(minutes: 1), now: noon);
    final KitchenTimer a = KitchenTimer.start(id: 'a', name: '', duration: const Duration(minutes: 1), now: noon);
    final SavedTime tb = SavedTime(id: 'b', name: 'B', duration: const Duration(minutes: 1), lastUsedAt: noon);
    final SavedTime ta = SavedTime(id: 'a', name: 'A', duration: const Duration(minutes: 1), lastUsedAt: noon);

    await repository.saveTimer(b);
    await repository.saveTimer(a);
    await repository.saveSavedTime(tb);
    await repository.saveSavedTime(ta);

    expect(await repository.getTimers(), <KitchenTimer>[a, b]);
    expect(await repository.getSavedTimes(), <SavedTime>[ta, tb]);
    await repository.close();
  });
}
