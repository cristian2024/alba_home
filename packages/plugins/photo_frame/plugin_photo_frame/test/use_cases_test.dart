import 'dart:async';

import 'package:async/async.dart';
import 'package:core_photo_source/core_photo_source.dart';
import 'package:core_photo_source/testing.dart';
import 'package:core_utils/core_utils.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:photo_frame_contract/photo_frame_contract.dart';
import 'package:photo_frame_contract/testing.dart';
import 'package:photo_frame_domain/photo_frame_domain.dart';
import 'package:photo_frame_domain/testing.dart';
import 'package:plugin_photo_frame/src/domain/photo_frame_service.dart';

import 'helpers/harness.dart';

void main() {
  const Duration fiveMinutes = Duration(minutes: 5);
  const PhotoFrameSettings byName = PhotoFrameSettings(order: PhotoOrder.byName);

  /// Servicio arrancado sobre una fuente en memoria.
  Future<(PhotoFrameService, InMemoryPhotoSource, InMemoryPhotoFrameRepository, FixedClock)> started({
    List<String> photos = const <String>['a.jpg', 'b.jpg', 'c.jpg'],
    PhotoAccess access = PhotoAccess.granted,
    PhotoFrameSettings settings = byName,
    InMemoryPhotoFrameRepository? repository,
  }) async {
    final InMemoryPhotoSource source = InMemoryPhotoSource(access: access);
    for (final String photo in photos) {
      source.put(photo, noon);
    }
    final InMemoryPhotoFrameRepository store = repository ?? InMemoryPhotoFrameRepository(settings: settings);
    final FixedClock clock = FixedClock(noon);
    final PhotoFrameService service = PhotoFrameService(source: source, repository: store, clock: clock);
    await service.start();
    addTearDown(() async {
      await service.dispose();
      await source.close();
    });
    return (service, source, store, clock);
  }

  group('PhotoFrameService como CurrentPhotoQuery', () {
    // La foto actual la fija la carpeta: con una sola foto, es esa.
    final Map<CurrentPhotoQuery, InMemoryPhotoSource> sources = <CurrentPhotoQuery, InMemoryPhotoSource>{};
    currentPhotoQueryContract(
      'PhotoFrameService',
      create: () async {
        final InMemoryPhotoSource source = InMemoryPhotoSource();
        final PhotoFrameService service = PhotoFrameService(
          source: source,
          repository: InMemoryPhotoFrameRepository(),
          clock: FixedClock(noon),
        );
        await service.start();
        sources[service] = source;
        return service;
      },
      setPhoto: (CurrentPhotoQuery query, CurrentPhoto? photo) async {
        final InMemoryPhotoSource source = sources[query]!..clear();
        if (photo != null) {
          source.put(photo.id, noon, path: photo.filePath);
        }
        await Future<void>.delayed(Duration.zero);
      },
      dispose: (CurrentPhotoQuery query) async {
        await (query as PhotoFrameService).dispose();
        await sources.remove(query)!.close();
      },
    );
  });

  test('al arrancar, lee los ajustes, el permiso y la carpeta y muestra la primera', () async {
    final (PhotoFrameService service, _, InMemoryPhotoFrameRepository repository, _) = await started();

    expect(service.current.loaded, isTrue);
    expect(service.current.access, PhotoAccess.granted);
    expect(service.current.photoCount, 3);
    expect(service.current.settings, byName);
    expect(service.current.current!.id, 'a.jpg');
    expect(await service.watchCurrentPhoto().first, const CurrentPhoto(id: 'a.jpg', filePath: '/fotos/a.jpg'));
    expect(await repository.getProgress(), SlideshowProgress(photoId: 'a.jpg', shownAt: noon));
  });

  test('sin fotos no hay foto para el reloj', () async {
    final (PhotoFrameService service, _, _, _) = await started(photos: const <String>[]);

    expect(service.current.photoCount, 0);
    expect(service.current.current, isNull);
    expect(await service.watchCurrentPhoto().first, isNull);
  });

  test('cambia de foto con tick cuando pasa el intervalo, y el reloj se entera', () async {
    final (PhotoFrameService service, _, _, FixedClock clock) = await started();
    final StreamQueue<CurrentPhoto?> photos = StreamQueue<CurrentPhoto?>(service.watchCurrentPhoto());
    expect((await photos.next)!.id, 'a.jpg');

    clock.advance(const Duration(minutes: 4));
    await service.tick();
    expect(service.current.current!.id, 'a.jpg');

    clock.advance(const Duration(minutes: 1));
    await service.tick();
    expect((await photos.next)!.id, 'b.jpg');
    await photos.cancel();
  });

  test('sigue donde iba tras reiniciar', () async {
    final InMemoryPhotoFrameRepository repository = InMemoryPhotoFrameRepository(
      settings: byName,
      progress: SlideshowProgress(photoId: 'b.jpg', shownAt: noon.subtract(const Duration(minutes: 2))),
    );
    final (PhotoFrameService service, _, _, _) = await started(repository: repository);

    expect(service.current.current!.id, 'b.jpg');
  });

  test('sin mostrar fotos, el reloj va sin foto aunque la presentación siga', () async {
    final (PhotoFrameService service, _, InMemoryPhotoFrameRepository repository, _) = await started();
    final StreamQueue<CurrentPhoto?> photos = StreamQueue<CurrentPhoto?>(service.watchCurrentPhoto());
    expect(await photos.next, isNotNull);

    await service.setShowPhotos(false);

    expect(await photos.next, isNull);
    expect(service.current.current!.id, 'a.jpg');
    expect((await repository.getSettings()).showPhotos, isFalse);

    await service.setShowPhotos(true);
    expect((await photos.next)!.id, 'a.jpg');
    await photos.cancel();
  });

  test('guarda el intervalo y el orden; repetir el mismo no guarda ni avisa', () async {
    final (PhotoFrameService service, _, InMemoryPhotoFrameRepository repository, FixedClock clock) = await started();
    final List<PhotoFrameSnapshot> changes = <PhotoFrameSnapshot>[];
    final StreamSubscription<PhotoFrameSnapshot> subscription = service.changes.listen(changes.add);

    await service.setInterval(PhotoInterval.hour1);
    await service.setOrder(PhotoOrder.newestFirst);
    await service.setOrder(PhotoOrder.newestFirst);
    await Future<void>.delayed(Duration.zero);

    expect(await repository.getSettings(), const PhotoFrameSettings(interval: PhotoInterval.hour1, order: PhotoOrder.newestFirst));
    expect(changes, hasLength(2));

    clock.advance(fiveMinutes);
    await service.tick();
    expect(service.current.current!.id, 'a.jpg', reason: 'cada hora: aún no toca');
    await subscription.cancel();
  });

  test('si se borra la foto que se ve, pasa a la primera', () async {
    final (PhotoFrameService service, InMemoryPhotoSource source, _, FixedClock clock) = await started();
    clock.advance(fiveMinutes);
    await service.tick();
    expect(service.current.current!.id, 'b.jpg');

    source.remove('b.jpg');
    await Future<void>.delayed(Duration.zero);

    expect(service.current.photoCount, 2);
    expect(service.current.current!.id, 'a.jpg');
  });

  group('permiso', () {
    test('sin permiso no hay fotos; al darlo se leen al momento', () async {
      final (PhotoFrameService service, InMemoryPhotoSource source, _, _) =
          await started(access: PhotoAccess.denied);
      expect(service.current.access, PhotoAccess.denied);
      expect(service.current.photoCount, 0);

      await service.requestAccess();
      await Future<void>.delayed(Duration.zero);

      expect(source.requests, 1);
      expect(service.current.access, PhotoAccess.granted);
      expect(service.current.photoCount, 3);
      expect(service.current.current!.id, 'a.jpg');
    });

    test('si se niega, se queda sin permiso', () async {
      final (PhotoFrameService service, InMemoryPhotoSource source, _, _) =
          await started(access: PhotoAccess.denied);
      source.accessOnRequest = PhotoAccess.blocked;

      await service.requestAccess();

      expect(service.current.access, PhotoAccess.blocked);
      expect(service.current.photoCount, 0);
    });

    test('al volver de los ajustes del sistema con el permiso dado, lee la carpeta', () async {
      final (PhotoFrameService service, InMemoryPhotoSource source, _, _) =
          await started(access: PhotoAccess.blocked, photos: const <String>[]);
      await service.refreshAccess();
      expect(service.current.access, PhotoAccess.blocked);

      // Con la carpeta vacía, la lista no cambia: solo refreshAccess lo nota.
      source.currentAccess = PhotoAccess.granted;
      await service.refreshAccess();

      expect(service.current.access, PhotoAccess.granted);
      expect(service.current.photoCount, 0);
    });
  });

  test('PhotoFrameSnapshot: copyWith y lo que ve el reloj', () {
    final PhotoFile photo = PhotoFile(id: 'a.jpg', path: '/f/a.jpg', modifiedAt: noon);
    final PhotoFrameSnapshot snapshot = PhotoFrameSnapshot(current: photo);

    expect(snapshot.copyWith(), snapshot);
    expect(snapshot.copyWith(current: () => null).current, isNull);
    expect(snapshot.shown, const CurrentPhoto(id: 'a.jpg', filePath: '/f/a.jpg'));
    expect(snapshot.copyWith(settings: const PhotoFrameSettings(showPhotos: false)).shown, isNull);
  });

  test('tras dispose no avisa más', () async {
    final InMemoryPhotoSource source = InMemoryPhotoSource()..put('a.jpg', noon);
    final PhotoFrameService service =
        PhotoFrameService(source: source, repository: InMemoryPhotoFrameRepository(), clock: FixedClock(noon));
    await service.start();
    final Future<List<PhotoFrameSnapshot>> all = service.changes.toList();

    await service.dispose();
    source.put('b.jpg', noon);
    await Future<void>.delayed(Duration.zero);

    expect(await all, isEmpty);
    await source.close();
  });
}
