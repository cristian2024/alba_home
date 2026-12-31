import 'package:equatable/equatable.dart';

/// El horario de noche en hora local, en minutos desde medianoche. Si [end] es
/// anterior a [start], la noche cruza la medianoche.
class NightHours extends Equatable {
  /// Lanza [ArgumentError] si alguno no va de 0 a 1439 o si son iguales.
  NightHours({required this.start, required this.end}) {
    if (!<int>[start, end].every(_isMinuteOfDay)) {
      throw ArgumentError(
        'De $start a $end: van de 0 a ${Duration.minutesPerDay - 1}',
      );
    }
    if (start == end) {
      throw ArgumentError(
        'La noche no puede empezar y terminar a la misma hora',
      );
    }
  }

  /// A partir de este minuto es de noche.
  final int start;

  /// Desde este minuto ya no lo es.
  final int end;

  static bool _isMinuteOfDay(int minutes) =>
      minutes >= 0 && minutes < Duration.minutesPerDay;

  /// Si es de noche a los [minutesOfDay] minutos desde medianoche.
  bool includes(int minutesOfDay) => start < end
      ? minutesOfDay >= start && minutesOfDay < end
      : minutesOfDay >= start || minutesOfDay < end;

  @override
  List<Object?> get props => <Object?>[start, end];

  @override
  bool get stringify => true;
}
