import 'package:core_di/core_di.dart';
import 'package:core_photo_source/core_photo_source.dart';

import 'local_folder_photo_source.dart';
import 'native_photo_folder.dart';
import 'storage_permission.dart';

/// Registra [PhotoSource] sobre una carpeta local y [PhotoFolder], que la
/// abre en el gestor de archivos. Quien compone la app solo
/// lo elige; nadie más ve `dart:io` ni `permission_handler`.
///
/// La app declara en su manifiesto `READ_EXTERNAL_STORAGE`,
/// `WRITE_EXTERNAL_STORAGE` y, para leer la carpeta compartida con rutas en
/// Android 10, `android:requestLegacyExternalStorage="true"`.
class PhotoSourceLocalFolderModule implements DependencyModule {
  const PhotoSourceLocalFolderModule({
    this.folderPath = defaultFolderPath,
    this.permission = const PermissionHandlerStoragePermission(),
  });

  /// Alba › Fotos en el almacenamiento compartido, como se ve por USB.
  static const String defaultFolderPath = '/storage/emulated/0/Alba/Fotos';

  final String folderPath;
  final StoragePermission permission;

  @override
  Future<void> register(ServiceLocator services) async => services
    ..registerSingleton<PhotoSource>(LocalFolderPhotoSource(folderPath: folderPath, permission: permission))
    ..registerSingleton<PhotoFolder>(NativePhotoFolder(folderPath: folderPath));
}
