import 'photo_access.dart';
import 'photo_file.dart';

/// Fotos locales del aparato, por ejemplo las de una carpeta a la que llegan
/// por USB. Toda implementación pasa `photoSourceContract` de
/// `package:core_photo_source/testing.dart`.
abstract interface class PhotoSource {
  /// Si la app puede leer las fotos ahora.
  Future<PhotoAccess> access();

  /// Pide permiso para leer las fotos y devuelve cómo queda. Si el sistema ya
  /// no muestra la petición ([PhotoAccess.blocked]), abre sus ajustes.
  Future<PhotoAccess> requestAccess();

  /// Emite las fotos al suscribirse y cada vez que cambian (llega, se borra o
  /// se sustituye una), ordenadas por [PhotoFile.id] y sin repetir listas
  /// iguales seguidas. Sin permiso, la lista está vacía.
  Stream<List<PhotoFile>> watchPhotos();
}
