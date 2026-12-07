import 'package:equatable/equatable.dart';

/// El volumen de 04.2, en pasos del 10 % entre el 10 % y el 100 %.
class SoundVolume extends Equatable {
  SoundVolume(this.percent) {
    if (percent < min || percent > max || percent % step != 0) {
      throw ArgumentError.value(percent, 'percent', 'debe estar entre $min y $max, de $step en $step');
    }
  }

  /// El 40 % de Penpot.
  factory SoundVolume.standard() => SoundVolume(standardPercent);

  static const int min = 10;
  static const int max = 100;
  static const int step = 10;
  static const int standardPercent = 40;

  final int percent;

  /// Para el reproductor: de 0,1 a 1.
  double get level => percent / max;

  bool get canDecrease => percent > min;

  bool get canIncrease => percent < max;

  /// Un paso menos, sin bajar del mínimo.
  SoundVolume decreased() => canDecrease ? SoundVolume(percent - step) : this;

  /// Un paso más, sin pasar del máximo.
  SoundVolume increased() => canIncrease ? SoundVolume(percent + step) : this;

  @override
  List<Object?> get props => <Object?>[percent];

  @override
  bool get stringify => true;
}
