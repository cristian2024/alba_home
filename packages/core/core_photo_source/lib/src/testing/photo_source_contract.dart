import 'package:async/async.dart';
import 'package:test/test.dart';

import '../photo_file.dart';
import '../photo_source.dart';

/// Lo que necesita `photoSourceContract`: una fuente con permiso y la forma
/// de cambiar sus fotos desde fuera (como si llegaran por USB).
abstract interface class PhotoSourceFixture {
  PhotoSource get source;

  /// Añade la foto [name] o la sustituye, con [modifiedAt] como fecha.
  Future<void> put(String name, DateTime modifiedAt);

  /// Borra la foto [name].
  Future<void> remove(String name);

  /// Espera a que la fuente note los cambios (en una carpeta real, a la
  /// siguiente revisión).
  Future<void> settle();

  Future<void> dispose();
}

/// Tests de contrato de [PhotoSource]. Toda implementación debe pasarlos.
///
/// - [create] devuelve una fuente vacía y con permiso para cada test.
void photoSourceContract(String implementation, {required Future<PhotoSourceFixture> Function() create}) {
  group('PhotoSource ($implementation)', () {
    late PhotoSourceFixture fixture;
    final DateTime monday = DateTime.utc(2026, 11, 16, 9);
    final DateTime tuesday = DateTime.utc(2026, 11, 17, 9);

    setUp(() async => fixture = await create());
    tearDown(() async => fixture.dispose());

    test('con permiso, access da granted', () async {
      expect((await fixture.source.access()).isGranted, isTrue);
    });

    test('vacía emite una lista vacía al suscribirse', () async {
      expect(await fixture.source.watchPhotos().first, isEmpty);
    });

    test('emite las fotos ordenadas por id, con su fecha en UTC', () async {
      await fixture.put('b.jpg', tuesday);
      await fixture.put('a.jpg', monday);
      await fixture.settle();

      final List<PhotoFile> photos = await fixture.source.watchPhotos().first;

      expect(photos.map((PhotoFile p) => p.id), <String>['a.jpg', 'b.jpg']);
      expect(photos.first.modifiedAt, monday);
      expect(photos.first.modifiedAt.isUtc, isTrue);
      expect(photos.first.path, endsWith('a.jpg'));
    });

    test('emite cada cambio sin repetir listas iguales', () async {
      final StreamQueue<List<PhotoFile>> lists = StreamQueue<List<PhotoFile>>(fixture.source.watchPhotos());
      expect(await lists.next, isEmpty);

      await fixture.put('a.jpg', monday);
      await fixture.settle();
      expect((await lists.next).map((PhotoFile p) => p.id), <String>['a.jpg']);

      await fixture.settle();
      await fixture.put('a.jpg', tuesday);
      await fixture.settle();
      expect((await lists.next).single.modifiedAt, tuesday);

      await fixture.remove('a.jpg');
      await fixture.settle();
      expect(await lists.next, isEmpty);
      await lists.cancel();
    });
  });
}
