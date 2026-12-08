import 'package:equatable/equatable.dart';

/// Cada cuánto cambia la foto.
enum PhotoInterval {
  minute1(1),
  minutes5(5),
  minutes15(15),
  minutes30(30),
  hour1(60);

  const PhotoInterval(this.minutes);

  final int minutes;

  Duration get duration => Duration(minutes: minutes);

  /// El de Penpot (06.2): cada 5 minutos.
  static const PhotoInterval standard = PhotoInterval.minutes5;
}

/// En qué orden pasan las fotos.
enum PhotoOrder {
  /// Al azar, sin repetir ninguna hasta pasar por todas.
  shuffled,

  /// Por nombre de archivo.
  byName,

  /// Las más recientes primero.
  newestFirst;

  /// El de Penpot (06.2): al azar.
  static const PhotoOrder standard = PhotoOrder.shuffled;
}

/// Los ajustes de la presentación (06.2).
class PhotoFrameSettings extends Equatable {
  const PhotoFrameSettings({
    this.interval = PhotoInterval.standard,
    this.order = PhotoOrder.standard,
    this.showPhotos = true,
  });

  final PhotoInterval interval;

  final PhotoOrder order;

  /// Si el reloj muestra las fotos de día. De noche va siempre sobre negro.
  final bool showPhotos;

  PhotoFrameSettings copyWith({PhotoInterval? interval, PhotoOrder? order, bool? showPhotos}) => PhotoFrameSettings(
        interval: interval ?? this.interval,
        order: order ?? this.order,
        showPhotos: showPhotos ?? this.showPhotos,
      );

  @override
  List<Object?> get props => <Object?>[interval, order, showPhotos];

  @override
  bool get stringify => true;
}
