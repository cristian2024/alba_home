import 'package:core_photo_source/core_photo_source.dart';

import 'domain/photo_frame_service.dart';

/// Todo lo que necesitan las pantallas de las fotos. El plugin lo registra
/// en su scope de `core_di` durante `initialize()`.
class PhotoFrameDependencies {
  const PhotoFrameDependencies({required this.service, this.folder});

  final PhotoFrameService service;

  /// La carpeta, para abrirla en el gestor de archivos. Sin ella, las
  /// pantallas no ofrecen abrirla.
  final PhotoFolder? folder;
}
