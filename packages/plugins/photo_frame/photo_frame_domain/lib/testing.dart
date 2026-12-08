/// Dobles de prueba y tests de contrato de `photo_frame_domain`.
library;

import 'photo_frame_domain.dart';

export 'src/testing/photo_frame_repository_contract.dart';

/// [PhotoFrameRepository] en memoria. Cumple `photoFrameRepositoryContract`.
class InMemoryPhotoFrameRepository implements PhotoFrameRepository {
  InMemoryPhotoFrameRepository({PhotoFrameSettings? settings, SlideshowProgress? progress})
      : _settings = settings,
        _progress = progress;

  PhotoFrameSettings? _settings;
  SlideshowProgress? _progress;

  @override
  Future<PhotoFrameSettings> getSettings() async => _settings ?? const PhotoFrameSettings();

  @override
  Future<void> saveSettings(PhotoFrameSettings settings) async => _settings = settings;

  @override
  Future<SlideshowProgress> getProgress() async => _progress ?? SlideshowProgress.start();

  @override
  Future<void> saveProgress(SlideshowProgress progress) async => _progress = progress;
}
