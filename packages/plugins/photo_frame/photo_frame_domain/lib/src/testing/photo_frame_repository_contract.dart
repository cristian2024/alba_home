import 'package:test/test.dart';

import '../photo_frame_repository.dart';
import '../photo_frame_settings.dart';
import '../slideshow_progress.dart';

/// Tests de contrato de [PhotoFrameRepository]. Toda implementación debe
/// pasarlos.
///
/// - [create] devuelve un repositorio vacío.
/// - [dispose], si se da, lo libera al terminar.
void photoFrameRepositoryContract(
  String implementation, {
  required Future<PhotoFrameRepository> Function() create,
  Future<void> Function(PhotoFrameRepository repository)? dispose,
}) {
  group('PhotoFrameRepository ($implementation)', () {
    late PhotoFrameRepository repository;

    setUp(() async => repository = await create());
    tearDown(() async => dispose?.call(repository));

    test('vacío da los ajustes de Penpot y la presentación sin empezar', () async {
      expect(await repository.getSettings(), const PhotoFrameSettings());
      expect(await repository.getProgress(), SlideshowProgress.start());
    });

    test('guarda y sustituye los ajustes, con cada intervalo y cada orden', () async {
      for (final PhotoInterval interval in PhotoInterval.values) {
        for (final PhotoOrder order in PhotoOrder.values) {
          final PhotoFrameSettings settings = PhotoFrameSettings(interval: interval, order: order, showPhotos: false);
          await repository.saveSettings(settings);
          expect(await repository.getSettings(), settings);
        }
      }
      await repository.saveSettings(const PhotoFrameSettings(showPhotos: true));
      expect((await repository.getSettings()).showPhotos, isTrue);
    });

    test('guarda y sustituye por dónde va la presentación, en UTC', () async {
      final SlideshowProgress progress =
          SlideshowProgress(photoId: 'vacaciones/playa.jpg', shownAt: DateTime.utc(2026, 11, 18, 7, 41), round: 3);
      await repository.saveProgress(progress);
      expect(await repository.getProgress(), progress);
      expect((await repository.getProgress()).shownAt!.isUtc, isTrue);

      await repository.saveProgress(SlideshowProgress.start());
      expect(await repository.getProgress(), SlideshowProgress.start());
    });
  });
}
