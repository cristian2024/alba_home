import 'photo_frame_settings.dart';
import 'slideshow_progress.dart';

/// Dónde se guardan los ajustes del marco de fotos y por dónde va la
/// presentación. Toda implementación pasa `photoFrameRepositoryContract` de
/// `package:photo_frame_domain/testing.dart`.
abstract interface class PhotoFrameRepository {
  /// Los guardados, o los de por defecto si aún no hay.
  Future<PhotoFrameSettings> getSettings();

  Future<void> saveSettings(PhotoFrameSettings settings);

  /// El guardado, o [SlideshowProgress.start] si aún no hay.
  Future<SlideshowProgress> getProgress();

  Future<void> saveProgress(SlideshowProgress progress);
}
