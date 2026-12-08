import 'dart:math';

import 'package:core_photo_source/core_photo_source.dart';
import 'package:equatable/equatable.dart';

import 'photo_frame_settings.dart';
import 'slideshow_progress.dart';

/// La foto que toca y por dónde queda la presentación.
class SlideshowStep extends Equatable {
  const SlideshowStep({required this.photo, required this.progress});

  /// La foto que toca, o `null` si no hay fotos.
  final PhotoFile? photo;

  final SlideshowProgress progress;

  @override
  List<Object?> get props => <Object?>[photo, progress];

  @override
  bool get stringify => true;
}

/// Reglas de la presentación. Funciones puras: lo que cambia (las fotos, la
/// hora, por dónde va) llega por parámetro.
abstract final class Slideshow {
  /// Las fotos en el orden de [order]. Al azar, cada [round] baraja de una
  /// forma distinta pero siempre igual para la misma vuelta, así que reiniciar
  /// la app no cambia el orden.
  static List<PhotoFile> arrange(List<PhotoFile> photos, PhotoOrder order, {int round = 0}) {
    final List<PhotoFile> byName = List<PhotoFile>.of(photos)..sort((PhotoFile a, PhotoFile b) => a.id.compareTo(b.id));
    switch (order) {
      case PhotoOrder.byName:
        return byName;
      case PhotoOrder.newestFirst:
        // Entre dos de la misma fecha, por nombre (sort de Dart no es estable).
        return byName
          ..sort((PhotoFile a, PhotoFile b) {
            final int byDate = b.modifiedAt.compareTo(a.modifiedAt);
            return byDate != 0 ? byDate : a.id.compareTo(b.id);
          });
      case PhotoOrder.shuffled:
        return byName..shuffle(Random(round));
    }
  }

  /// La foto que toca a las [now] (UTC) según [settings] y por dónde iba
  /// ([progress]).
  ///
  /// - Sin fotos, no hay foto y el progreso no cambia.
  /// - Si la foto que se ve sigue en la carpeta y no ha pasado el intervalo,
  ///   sigue la misma.
  /// - Si pasó el intervalo, toca la siguiente; tras la última empieza otra
  ///   vuelta (al azar, barajada de nuevo y sin repetir la última foto).
  /// - Si es la primera vez o la foto que se veía ya no está, empieza por la
  ///   primera.
  static SlideshowStep advance({
    required List<PhotoFile> photos,
    required PhotoFrameSettings settings,
    required SlideshowProgress progress,
    required DateTime now,
  }) {
    if (photos.isEmpty) {
      return SlideshowStep(photo: null, progress: progress);
    }
    final List<PhotoFile> arranged = arrange(photos, settings.order, round: progress.round);
    final int index = arranged.indexWhere((PhotoFile photo) => photo.id == progress.photoId);
    final DateTime? shownAt = progress.shownAt;
    if (index < 0 || shownAt == null) {
      return _show(arranged.first, progress.round, now);
    }
    if (now.difference(shownAt) < settings.interval.duration) {
      return SlideshowStep(photo: arranged[index], progress: progress);
    }
    if (index + 1 < arranged.length) {
      return _show(arranged[index + 1], progress.round, now);
    }
    final int round = progress.round + 1;
    final List<PhotoFile> next = arrange(photos, settings.order, round: round);
    final PhotoFile first = next.first.id == progress.photoId && next.length > 1 ? next[1] : next.first;
    return _show(first, round, now);
  }

  static SlideshowStep _show(PhotoFile photo, int round, DateTime now) =>
      SlideshowStep(photo: photo, progress: SlideshowProgress(photoId: photo.id, shownAt: now, round: round));
}
