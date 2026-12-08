import 'package:equatable/equatable.dart';

/// Por dónde va la presentación: la foto que se ve, desde cuándo y en qué
/// vuelta está. Se guarda para seguir donde iba tras reiniciar la app.
class SlideshowProgress extends Equatable {
  SlideshowProgress({this.photoId, DateTime? shownAt, this.round = 0}) : shownAt = shownAt?.toUtc();

  /// Aún no se ha mostrado ninguna foto.
  SlideshowProgress.start() : this();

  /// La foto que se ve, o `null` si aún no se mostró ninguna.
  final String? photoId;

  /// Desde cuándo se ve, en UTC.
  final DateTime? shownAt;

  /// Cuántas vueltas completas lleva. Cada vuelta al azar baraja distinto.
  final int round;

  @override
  List<Object?> get props => <Object?>[photoId, shownAt, round];

  @override
  bool get stringify => true;
}
