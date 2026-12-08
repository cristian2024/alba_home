import 'package:async/async.dart';
import 'package:core_photo_source/core_photo_source.dart';
import 'package:core_photo_source/testing.dart';
import 'package:test/test.dart';

void main() {
  photoSourceContract('InMemoryPhotoSource', create: () async => InMemoryPhotoSourceFixture());

  final DateTime monday = DateTime.utc(2026, 11, 16, 9);

  group('InMemoryPhotoSource', () {
    test('sin permiso no da fotos y, al darlo, las emite', () async {
      final InMemoryPhotoSource source = InMemoryPhotoSource(access: PhotoAccess.denied)..put('a.jpg', monday);
      final StreamQueue<List<PhotoFile>> lists = StreamQueue<List<PhotoFile>>(source.watchPhotos());

      expect(await lists.next, isEmpty);
      expect(await source.requestAccess(), PhotoAccess.granted);
      expect(source.requests, 1);
      expect((await lists.next).single.id, 'a.jpg');

      await lists.cancel();
      await source.close();
    });

    test('put admite otra ruta y clear las borra todas', () async {
      final InMemoryPhotoSource source = InMemoryPhotoSource()..put('a.jpg', monday, path: '/sdcard/a.jpg');
      expect((await source.watchPhotos().first).single.path, '/sdcard/a.jpg');

      source.clear();
      expect(await source.watchPhotos().first, isEmpty);
      await source.close();
    });

    test('requestAccess deja lo que elegiría la persona', () async {
      final InMemoryPhotoSource source =
          InMemoryPhotoSource(access: PhotoAccess.denied, accessOnRequest: PhotoAccess.blocked);

      expect(await source.requestAccess(), PhotoAccess.blocked);
      expect(await source.access(), PhotoAccess.blocked);
      await source.close();
    });

    test('cerrar la fuente cierra el stream', () async {
      final InMemoryPhotoSource source = InMemoryPhotoSource();
      final Future<List<List<PhotoFile>>> all = source.watchPhotos().toList();
      await Future<void>.delayed(Duration.zero);
      await source.close();

      expect(await all, hasLength(1));
    });
  });

  group('PhotoAccess', () {
    test('solo granted deja leer', () {
      expect(PhotoAccess.values.where((PhotoAccess a) => a.isGranted), <PhotoAccess>[PhotoAccess.granted]);
    });
  });

  group('PhotoFile', () {
    test('guarda la fecha en UTC y se compara por valor', () {
      final DateTime local = DateTime(2026, 11, 16, 9);
      final PhotoFile a = PhotoFile(id: 'a.jpg', path: '/f/a.jpg', modifiedAt: local);

      expect(a.modifiedAt.isUtc, isTrue);
      expect(a, PhotoFile(id: 'a.jpg', path: '/f/a.jpg', modifiedAt: local.toUtc()));
      expect(a, isNot(PhotoFile(id: 'a.jpg', path: '/g/a.jpg', modifiedAt: local)));
      expect(a.toString(), contains('a.jpg'));
    });
  });

  group('InMemoryPhotoFolder', () {
    test('cuenta las aperturas y devuelve lo que fija el test', () async {
      final InMemoryPhotoFolder folder = InMemoryPhotoFolder();

      expect(await folder.open(), isTrue);
      folder.opens = false;
      expect(await folder.open(), isFalse);
      expect(folder.openCount, 2);
    });
  });
}
