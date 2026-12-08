import 'package:core_photo_source/core_photo_source.dart';
import 'package:photo_frame_domain/photo_frame_domain.dart';
import 'package:photo_frame_domain/testing.dart';
import 'package:test/test.dart';

void main() {
  photoFrameRepositoryContract('InMemoryPhotoFrameRepository', create: () async => InMemoryPhotoFrameRepository());

  final DateTime start = DateTime.utc(2026, 11, 18, 12);
  PhotoFile photo(String id, {int day = 1}) =>
      PhotoFile(id: id, path: '/fotos/$id', modifiedAt: DateTime.utc(2026, 11, day));
  final List<PhotoFile> photos = <PhotoFile>[photo('c.jpg', day: 2), photo('a.jpg', day: 3), photo('b.jpg', day: 1)];
  List<String> ids(List<PhotoFile> list) => list.map((PhotoFile p) => p.id).toList();

  group('PhotoInterval y PhotoOrder', () {
    test('los de Penpot son cada 5 minutos y al azar', () {
      expect(PhotoInterval.standard.duration, const Duration(minutes: 5));
      expect(PhotoInterval.values.map((PhotoInterval i) => i.minutes), <int>[1, 5, 15, 30, 60]);
      expect(PhotoOrder.standard, PhotoOrder.shuffled);
    });
  });

  group('PhotoFrameSettings', () {
    test('por defecto, los de Penpot con las fotos a la vista', () {
      expect(
        const PhotoFrameSettings(),
        const PhotoFrameSettings(interval: PhotoInterval.minutes5, order: PhotoOrder.shuffled, showPhotos: true),
      );
    });

    test('copyWith cambia solo lo que se pide', () {
      const PhotoFrameSettings settings = PhotoFrameSettings();

      expect(settings.copyWith(), settings);
      expect(settings.copyWith(interval: PhotoInterval.hour1).interval, PhotoInterval.hour1);
      expect(settings.copyWith(order: PhotoOrder.byName).order, PhotoOrder.byName);
      expect(settings.copyWith(showPhotos: false).showPhotos, isFalse);
      expect(settings.toString(), contains('minutes5'));
    });
  });

  group('SlideshowProgress', () {
    test('guarda la hora en UTC y se compara por valor', () {
      final SlideshowProgress progress = SlideshowProgress(photoId: 'a.jpg', shownAt: DateTime(2026, 11, 18, 7));

      expect(progress.shownAt!.isUtc, isTrue);
      expect(progress, SlideshowProgress(photoId: 'a.jpg', shownAt: DateTime(2026, 11, 18, 7).toUtc()));
      expect(SlideshowProgress.start(), SlideshowProgress());
      expect(progress.toString(), contains('a.jpg'));
    });
  });

  group('Slideshow.arrange', () {
    test('por nombre y las más recientes primero', () {
      expect(ids(Slideshow.arrange(photos, PhotoOrder.byName)), <String>['a.jpg', 'b.jpg', 'c.jpg']);
      expect(ids(Slideshow.arrange(photos, PhotoOrder.newestFirst)), <String>['a.jpg', 'c.jpg', 'b.jpg']);
    });

    test('las de la misma fecha van por nombre', () {
      final List<PhotoFile> same = <PhotoFile>[photo('z.jpg'), photo('m.jpg'), photo('n.jpg', day: 5)];

      expect(ids(Slideshow.arrange(same, PhotoOrder.newestFirst)), <String>['n.jpg', 'm.jpg', 'z.jpg']);
    });

    test('al azar baraja igual en la misma vuelta y distinto en otra', () {
      final List<PhotoFile> many = <PhotoFile>[for (int i = 0; i < 20; i++) photo('f$i.jpg')];
      final List<String> round0 = ids(Slideshow.arrange(many, PhotoOrder.shuffled));

      expect(ids(Slideshow.arrange(many.reversed.toList(), PhotoOrder.shuffled)), round0);
      expect(ids(Slideshow.arrange(many, PhotoOrder.shuffled, round: 1)), isNot(round0));
      expect(round0.toSet(), many.map((PhotoFile p) => p.id).toSet());
    });

    test('no cambia la lista que recibe', () {
      final List<PhotoFile> copy = List<PhotoFile>.of(photos);
      Slideshow.arrange(photos, PhotoOrder.byName);

      expect(photos, copy);
    });
  });

  group('Slideshow.advance', () {
    const PhotoFrameSettings byName = PhotoFrameSettings(order: PhotoOrder.byName);

    SlideshowStep advance(SlideshowProgress progress, DateTime now,
            {List<PhotoFile>? list, PhotoFrameSettings settings = byName}) =>
        Slideshow.advance(photos: list ?? photos, settings: settings, progress: progress, now: now);

    test('sin fotos no hay foto y el progreso no cambia', () {
      final SlideshowProgress progress = SlideshowProgress(photoId: 'a.jpg', shownAt: start);

      expect(advance(progress, start, list: <PhotoFile>[]), SlideshowStep(photo: null, progress: progress));
    });

    test('la primera vez empieza por la primera', () {
      final SlideshowStep step = advance(SlideshowProgress.start(), start);

      expect(step.photo!.id, 'a.jpg');
      expect(step.progress, SlideshowProgress(photoId: 'a.jpg', shownAt: start));
    });

    test('sigue la misma hasta que pasa el intervalo', () {
      final SlideshowProgress progress = SlideshowProgress(photoId: 'a.jpg', shownAt: start);
      final SlideshowStep step = advance(progress, start.add(const Duration(minutes: 4, seconds: 59)));

      expect(step.photo!.id, 'a.jpg');
      expect(step.progress, same(progress));
    });

    test('pasado el intervalo, toca la siguiente', () {
      final DateTime later = start.add(const Duration(minutes: 5));
      final SlideshowStep step = advance(SlideshowProgress(photoId: 'a.jpg', shownAt: start), later);

      expect(step.photo!.id, 'b.jpg');
      expect(step.progress, SlideshowProgress(photoId: 'b.jpg', shownAt: later));
    });

    test('el intervalo es el de los ajustes', () {
      const PhotoFrameSettings everyHour = PhotoFrameSettings(order: PhotoOrder.byName, interval: PhotoInterval.hour1);
      final SlideshowProgress progress = SlideshowProgress(photoId: 'a.jpg', shownAt: start);

      expect(advance(progress, start.add(const Duration(minutes: 30)), settings: everyHour).photo!.id, 'a.jpg');
      expect(advance(progress, start.add(const Duration(hours: 1)), settings: everyHour).photo!.id, 'b.jpg');
    });

    test('tras la última empieza otra vuelta', () {
      final DateTime later = start.add(const Duration(minutes: 5));
      final SlideshowStep step = advance(SlideshowProgress(photoId: 'c.jpg', shownAt: start, round: 2), later);

      expect(step.photo!.id, 'a.jpg');
      expect(step.progress, SlideshowProgress(photoId: 'a.jpg', shownAt: later, round: 3));
    });

    test('al azar, la vuelta nueva no repite la última foto', () {
      const PhotoFrameSettings shuffled = PhotoFrameSettings();
      final List<PhotoFile> two = <PhotoFile>[photo('a.jpg'), photo('b.jpg')];
      for (int round = 0; round < 6; round++) {
        final String last = Slideshow.arrange(two, PhotoOrder.shuffled, round: round).last.id;
        final SlideshowStep step = advance(
          SlideshowProgress(photoId: last, shownAt: start, round: round),
          start.add(const Duration(minutes: 5)),
          list: two,
          settings: shuffled,
        );

        expect(step.photo!.id, isNot(last));
        expect(step.progress.round, round + 1);
      }
    });

    test('con una sola foto, la vuelta nueva la repite', () {
      final List<PhotoFile> one = <PhotoFile>[photo('a.jpg')];
      final SlideshowStep step = advance(
        SlideshowProgress(photoId: 'a.jpg', shownAt: start),
        start.add(const Duration(minutes: 5)),
        list: one,
      );

      expect(step.photo!.id, 'a.jpg');
      expect(step.progress.round, 1);
    });

    test('si la foto que se veía ya no está, empieza por la primera', () {
      final SlideshowStep step = advance(SlideshowProgress(photoId: 'borrada.jpg', shownAt: start, round: 4), start);

      expect(step.photo!.id, 'a.jpg');
      expect(step.progress, SlideshowProgress(photoId: 'a.jpg', shownAt: start, round: 4));
    });

    test('SlideshowStep se compara por valor', () {
      final SlideshowStep step = advance(SlideshowProgress.start(), start);

      expect(step, advance(SlideshowProgress.start(), start));
      expect(step.toString(), contains('a.jpg'));
    });
  });
}
