import 'dart:io';

import 'package:async/async.dart';
import 'package:core_di/core_di.dart';
import 'package:core_photo_source/core_photo_source.dart';
import 'package:core_photo_source/testing.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:photo_source_local_folder/photo_source_local_folder.dart';

/// Permiso fijo.
class FakeStoragePermission implements StoragePermission {
  FakeStoragePermission([this.access = PhotoAccess.granted]);

  PhotoAccess access;
  PhotoAccess onRequest = PhotoAccess.granted;

  @override
  Future<PhotoAccess> status() async => access;

  @override
  Future<PhotoAccess> request() async => access = onRequest;
}

const Duration checkEvery = Duration(milliseconds: 20);

/// Carpeta temporal con [LocalFolderPhotoSource].
class FolderFixture implements PhotoSourceFixture {
  FolderFixture({PhotoAccess access = PhotoAccess.granted})
      : root = Directory.systemTemp.createTempSync('alba_fotos'),
        permission = FakeStoragePermission(access);

  final Directory root;
  final FakeStoragePermission permission;

  String get folderPath => '${root.path}/Alba/Fotos';

  @override
  late final LocalFolderPhotoSource source =
      LocalFolderPhotoSource(folderPath: folderPath, permission: permission, checkEvery: checkEvery);

  @override
  Future<void> put(String name, DateTime modifiedAt) async {
    // Se escribe en un archivo oculto, que la fuente salta, y se mueve a su
    // sitio ya con la fecha: si la revisión llegara entre escribir y fechar,
    // vería la fecha de ahora.
    final File draft = File('$folderPath/.borrador');
    await draft.create(recursive: true);
    await draft.writeAsBytes(<int>[1, 2, 3]);
    await draft.setLastModified(modifiedAt);
    final File file = File('$folderPath/$name');
    await file.parent.create(recursive: true);
    await draft.rename(file.path);
  }

  @override
  Future<void> remove(String name) => File('$folderPath/$name').delete();

  @override
  Future<void> settle() => Future<void>.delayed(checkEvery * 4);

  @override
  Future<void> dispose() => root.delete(recursive: true);
}

void main() {
  photoSourceContract('LocalFolderPhotoSource', create: () async => FolderFixture());

  final DateTime monday = DateTime.utc(2026, 11, 16, 9);

  test('crea la carpeta, lee subcarpetas y salta lo que no es una foto', () async {
    final FolderFixture fixture = FolderFixture();
    await fixture.put('playa.JPG', monday);
    await fixture.put('viaje/montaña.webp', monday);
    await fixture.put('nota.txt', monday);
    await fixture.put('._playa.jpg', monday);
    await fixture.put('.ocultas/x.jpg', monday);
    await fixture.put('sin_extension', monday);

    final List<PhotoFile> photos = await fixture.source.watchPhotos().first;

    expect(photos.map((PhotoFile p) => p.id), <String>['playa.JPG', 'viaje/montaña.webp']);
    expect(photos.last.path, '${fixture.folderPath}/viaje/montaña.webp');
    await fixture.dispose();
  });

  test('con permiso y sin carpeta, la crea vacía', () async {
    final FolderFixture fixture = FolderFixture();

    expect(await fixture.source.watchPhotos().first, isEmpty);
    expect(Directory(fixture.folderPath).existsSync(), isTrue);
    await fixture.dispose();
  });

  test('sin permiso no da fotos, y al darlo aparecen', () async {
    final FolderFixture fixture = FolderFixture(access: PhotoAccess.denied);
    await fixture.put('playa.jpg', monday);
    final StreamQueue<List<PhotoFile>> lists = StreamQueue<List<PhotoFile>>(fixture.source.watchPhotos());

    expect(await fixture.source.access(), PhotoAccess.denied);
    expect(await lists.next, isEmpty);
    expect(await fixture.source.requestAccess(), PhotoAccess.granted);
    expect((await lists.next).single.id, 'playa.jpg');

    await lists.cancel();
    await fixture.dispose();
  });

  test('si no se puede leer la carpeta, no hay fotos', () async {
    final Directory root = Directory.systemTemp.createTempSync('alba_fotos');
    final File notAFolder = File('${root.path}/Fotos')..writeAsStringSync('x');
    final LocalFolderPhotoSource source =
        LocalFolderPhotoSource(folderPath: '${notAFolder.path}/dentro', permission: FakeStoragePermission());

    expect(await source.watchPhotos().first, isEmpty);
    await root.delete(recursive: true);
  });

  test('el módulo registra la fuente y la carpeta sobre Alba › Fotos', () async {
    final ServiceLocator services = ServiceLocator();
    await PhotoSourceLocalFolderModule(permission: FakeStoragePermission()).register(services);

    final PhotoSource source = services.get<PhotoSource>();
    expect(source, isA<LocalFolderPhotoSource>());
    expect((source as LocalFolderPhotoSource).folderPath, '/storage/emulated/0/Alba/Fotos');
    final PhotoFolder folder = services.get<PhotoFolder>();
    expect((folder as NativePhotoFolder).folderPath, '/storage/emulated/0/Alba/Fotos');
    await services.reset();
  });

  group('NativePhotoFolder', () {
    TestWidgetsFlutterBinding.ensureInitialized();
    final TestDefaultBinaryMessenger messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    tearDown(() => messenger.setMockMethodCallHandler(NativePhotoFolder.channel, null));

    test('pide al plugin abrir la carpeta y devuelve lo que contesta', () async {
      final List<MethodCall> calls = <MethodCall>[];
      bool answer = true;
      messenger.setMockMethodCallHandler(NativePhotoFolder.channel, (MethodCall call) async {
        calls.add(call);
        return answer;
      });
      const NativePhotoFolder folder = NativePhotoFolder(folderPath: '/fotos');

      expect(await folder.open(), isTrue);
      answer = false;
      expect(await folder.open(), isFalse);
      expect(calls.first.method, 'open');
      expect(calls.first.arguments, <String, Object?>{'path': '/fotos'});
    });

    test('sin plugin (fuera de Android) no abre nada', () async {
      expect(await const NativePhotoFolder(folderPath: '/fotos').open(), isFalse);
    });
  });
}
