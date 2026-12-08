import 'package:core_photo_source/core_photo_source.dart';
import 'package:permission_handler/permission_handler.dart';

/// El permiso de leer el almacenamiento compartido, detrás de una interfaz
/// para poder probar el adaptador sin dispositivo.
abstract interface class StoragePermission {
  Future<PhotoAccess> status();

  /// Pide el permiso; si el sistema ya no muestra la petición, abre los
  /// ajustes de la app.
  Future<PhotoAccess> request();
}

/// [StoragePermission] sobre `permission_handler` (`Permission.storage`, que
/// en Android 10 cubre leer y escribir en el almacenamiento compartido).
class PermissionHandlerStoragePermission implements StoragePermission {
  const PermissionHandlerStoragePermission();

  @override
  Future<PhotoAccess> status() async => _access(await Permission.storage.status);

  @override
  Future<PhotoAccess> request() async {
    if (await status() == PhotoAccess.blocked) {
      await openAppSettings();
      return status();
    }
    return _access(await Permission.storage.request());
  }

  static PhotoAccess _access(PermissionStatus status) => switch (status) {
        PermissionStatus.granted || PermissionStatus.limited => PhotoAccess.granted,
        PermissionStatus.permanentlyDenied || PermissionStatus.restricted => PhotoAccess.blocked,
        PermissionStatus.denied || PermissionStatus.provisional => PhotoAccess.denied,
      };
}
