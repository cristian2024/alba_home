import 'package:core_photo_source/core_photo_source.dart';
import 'package:flutter/services.dart';

/// [PhotoFolder] de Android: abre [folderPath] en el gestor de archivos (el
/// de Android si entiende carpetas; si no, la raíz del almacenamiento o el
/// gestor de Huawei, que abre donde se quedó). Crea la carpeta si no existe.
class NativePhotoFolder implements PhotoFolder {
  const NativePhotoFolder({required this.folderPath});

  /// Canal del plugin nativo.
  static const MethodChannel channel = MethodChannel('alba/photo_folder');

  final String folderPath;

  @override
  Future<bool> open() async {
    try {
      return await channel.invokeMethod<bool>('open', <String, Object?>{'path': folderPath}) ?? false;
    } on MissingPluginException {
      return false;
    }
  }
}
