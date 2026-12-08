import 'dart:async';
import 'dart:io';

import 'package:core_photo_source/core_photo_source.dart';

import 'storage_permission.dart';

/// [PhotoSource] sobre la carpeta [folderPath] y sus subcarpetas. Pasa
/// `photoSourceContract`.
///
/// - Revisa la carpeta al suscribirse y cada [checkEvery]: las fotos que
///   llegan por USB no avisan, y Android no siempre notifica los cambios de
///   una carpeta compartida.
/// - Con permiso, crea la carpeta si no existe, para que aparezca al conectar
///   el teléfono al ordenador.
/// - Lee `.jpg`, `.jpeg`, `.png` y `.webp`, y salta los archivos ocultos (los
///   `._` que deja macOS, por ejemplo).
class LocalFolderPhotoSource implements PhotoSource {
  LocalFolderPhotoSource({
    required this.folderPath,
    StoragePermission permission = const PermissionHandlerStoragePermission(),
    this.checkEvery = const Duration(seconds: 5),
  }) : _permission = permission;

  final String folderPath;
  final Duration checkEvery;
  final StoragePermission _permission;

  static const Set<String> extensions = <String>{'.jpg', '.jpeg', '.png', '.webp'};

  @override
  Future<PhotoAccess> access() => _permission.status();

  @override
  Future<PhotoAccess> requestAccess() => _permission.request();

  @override
  Stream<List<PhotoFile>> watchPhotos() {
    Timer? timer;
    List<PhotoFile>? last;
    bool checking = false;
    late final StreamController<List<PhotoFile>> controller;

    Future<void> check() async {
      if (checking) {
        return;
      }
      checking = true;
      try {
        final List<PhotoFile> photos = await _read();
        if (!controller.isClosed && (last == null || !_sameList(last!, photos))) {
          last = photos;
          controller.add(photos);
        }
      } finally {
        checking = false;
      }
    }

    controller = StreamController<List<PhotoFile>>(
      onListen: () {
        unawaited(check());
        timer = Timer.periodic(checkEvery, (_) => unawaited(check()));
      },
      onCancel: () {
        timer?.cancel();
        unawaited(controller.close());
      },
    );
    return controller.stream;
  }

  Future<List<PhotoFile>> _read() async {
    if (!(await _permission.status()).isGranted) {
      return const <PhotoFile>[];
    }
    final Directory folder = Directory(folderPath);
    final List<PhotoFile> photos = <PhotoFile>[];
    try {
      if (!await folder.exists()) {
        await folder.create(recursive: true);
      }
      await for (final FileSystemEntity entity in folder.list(recursive: true, followLinks: false)) {
        if (entity is! File) {
          continue;
        }
        final String id = entity.path.substring(folder.path.length + 1).replaceAll(Platform.pathSeparator, '/');
        if (!_isPhoto(id)) {
          continue;
        }
        photos.add(PhotoFile(id: id, path: entity.path, modifiedAt: await entity.lastModified()));
      }
    } on FileSystemException {
      // Sin acceso a la carpeta (o se borró mientras se leía): sin fotos.
      return const <PhotoFile>[];
    }
    return photos..sort((PhotoFile a, PhotoFile b) => a.id.compareTo(b.id));
  }

  static bool _isPhoto(String id) {
    if (id.split('/').any((String part) => part.startsWith('.'))) {
      return false;
    }
    final int dot = id.lastIndexOf('.');
    return dot >= 0 && extensions.contains(id.substring(dot).toLowerCase());
  }

  static bool _sameList(List<PhotoFile> a, List<PhotoFile> b) {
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
}
