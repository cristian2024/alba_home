import 'package:equatable/equatable.dart';

/// Hora de reloj de pared («20:00»), sin fecha ni zona.
class AgendaTime extends Equatable implements Comparable<AgendaTime> {
  /// Lanza [ArgumentError] si [hour] no va de 0 a 23 o [minute] de 0 a 59.
  AgendaTime(this.hour, this.minute) {
    if (hour < 0 || hour >= Duration.hoursPerDay) {
      throw ArgumentError.value(hour, 'hour', 'va de 0 a 23');
    }
    if (minute < 0 || minute >= Duration.minutesPerHour) {
      throw ArgumentError.value(minute, 'minute', 'va de 0 a 59');
    }
  }

  /// La hora que son [minutes] minutos desde medianoche (de 0 a 1439).
  AgendaTime.fromMinutes(int minutes)
    : this(
        minutes ~/ Duration.minutesPerHour,
        minutes % Duration.minutesPerHour,
      );

  final int hour;
  final int minute;

  /// Minutos desde medianoche.
  int get minutesOfDay => hour * Duration.minutesPerHour + minute;

  @override
  int compareTo(AgendaTime other) => minutesOfDay.compareTo(other.minutesOfDay);

  @override
  List<Object?> get props => <Object?>[hour, minute];

  @override
  String toString() =>
      '${hour.toString().padLeft(2, '0')}:${minute.toString().padLeft(2, '0')}';
}
