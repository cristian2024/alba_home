/// Dobles de prueba y tests de contrato de `core_photo_source`.
library;

import 'dart:async';

import 'core_photo_source.dart';
import 'src/testing/photo_source_contract.dart';

export 'src/testing/photo_source_contract.dart';

/// [PhotoSource] en memoria: el test fija las fotos y el permiso. Cumple
/// `photoSourceContract`.
class InMemoryPhotoSource implements PhotoSource {
  InMemoryPhotoSource({PhotoAccess access = PhotoAccess.granted, this.accessOnRequest = PhotoAccess.granted})
      : _access = access;

  final StreamController<void> _changes = StreamController<void>.broadcast();
  final Map<String, PhotoFile> _photos = <String, PhotoFile>{};
  PhotoAccess _access;

  /// Lo que deja [requestAccess] (lo que elegiría la persona).
  PhotoAccess accessOnRequest;

  /// Cuántas veces se pidió el permiso.
  int requests = 0;

  /// Cambia el permiso, como si se diera o quitara desde los ajustes.
  set currentAccess(PhotoAccess value) {
    _access = value;
    _changes.add(null);
  }

  /// Añade o sustituye la foto [id], en [path] o, si no se da, en
  /// `/fotos/<id>`.
  void put(String id, DateTime modifiedAt, {String? path}) {
    _photos[id] = PhotoFile(id: id, path: path ?? '/fotos/$id', modifiedAt: modifiedAt);
    _changes.add(null);
  }

  /// Borra la foto [id].
  void remove(String id) {
    _photos.remove(id);
    _changes.add(null);
  }

  /// Borra todas las fotos.
  void clear() {
    _photos.clear();
    _changes.add(null);
  }

  @override
  Future<PhotoAccess> access() async => _access;

  @override
  Future<PhotoAccess> requestAccess() async {
    requests++;
    currentAccess = accessOnRequest;
    return _access;
  }

  List<PhotoFile> _current() {
    if (!_access.isGranted) {
      return const <PhotoFile>[];
    }
    return _photos.values.toList()..sort((PhotoFile a, PhotoFile b) => a.id.compareTo(b.id));
  }

  @override
  Stream<List<PhotoFile>> watchPhotos() {
    List<PhotoFile>? last;
    StreamSubscription<void>? subscription;
    late final StreamController<List<PhotoFile>> controller;
    void emit() {
      final List<PhotoFile> photos = _current();
      if (last != null && _sameList(last!, photos)) {
        return;
      }
      last = photos;
      controller.add(photos);
    }

    controller = StreamController<List<PhotoFile>>(
      onListen: () {
        emit();
        subscription = _changes.stream.listen((_) => emit(), onDone: controller.close);
      },
      // No devuelve el futuro de cancel(): `first` lo esperaría y, con el
      // reloj simulado de testWidgets, no se completa.
      onCancel: () {
        unawaited(subscription?.cancel());
      },
    );
    return controller.stream;
  }

  /// Cierra el stream.
  Future<void> close() => _changes.close();
}

/// [PhotoFolder] en memoria: cuenta las veces que se abre y devuelve
/// [opens] (`false`, como si no hubiera app que la abra).
class InMemoryPhotoFolder implements PhotoFolder {
  InMemoryPhotoFolder({this.opens = true});

  /// Lo que devuelve [open].
  bool opens;

  /// Cuántas veces se pidió abrir la carpeta.
  int openCount = 0;

  @override
  Future<bool> open() async {
    openCount++;
    return opens;
  }
}

/// [PhotoSourceFixture] sobre [InMemoryPhotoSource].
class InMemoryPhotoSourceFixture implements PhotoSourceFixture {
  @override
  final InMemoryPhotoSource source = InMemoryPhotoSource();

  @override
  Future<void> put(String name, DateTime modifiedAt) async => source.put(name, modifiedAt);

  @override
  Future<void> remove(String name) async => source.remove(name);

  @override
  Future<void> settle() async {}

  @override
  Future<void> dispose() => source.close();
}

bool _sameList(List<PhotoFile> a, List<PhotoFile> b) {
  if (a.length != b.length) {
    return false;
  }
  for (int i = 0; i < a.length; i++) {
    if (a[i] != b[i]) {
      return false;
    }
  }
  return true;
}
