import 'package:photo_frame_domain/photo_frame_domain.dart';

import '../../i18n/strings.g.dart';

/// Textos de los ajustes de las fotos.
abstract final class PhotoFrameFormat {
  /// La opción en su ficha («5 min», «1 hora»).
  static String interval(PhotoInterval interval) {
    final PhotosTranslations$photos$interval$es strings = photosStrings.photos.interval;
    return switch (interval) {
      PhotoInterval.minute1 => strings.minute1,
      PhotoInterval.minutes5 => strings.minutes5,
      PhotoInterval.minutes15 => strings.minutes15,
      PhotoInterval.minutes30 => strings.minutes30,
      PhotoInterval.hour1 => strings.hour1,
    };
  }

  /// El valor en la fila de 06.2 («Cada 5 min», «Cada minuto»).
  static String every(PhotoInterval value) {
    final PhotosTranslations$photos$interval$es strings = photosStrings.photos.interval;
    return switch (value) {
      PhotoInterval.minute1 => strings.everyMinute,
      PhotoInterval.hour1 => strings.everyHour,
      _ => strings.every(interval: interval(value)),
    };
  }

  static String order(PhotoOrder order) {
    final PhotosTranslations$photos$order$es strings = photosStrings.photos.order;
    return switch (order) {
      PhotoOrder.shuffled => strings.shuffled,
      PhotoOrder.byName => strings.byName,
      PhotoOrder.newestFirst => strings.newestFirst,
    };
  }
}
