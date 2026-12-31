import '../night_hours.dart';

/// Horarios de noche para los tests, con las horas a la vista.
abstract final class NightHoursSamples {
  /// De 22:30 a 6:45, el de fábrica del reloj. Cruza la medianoche.
  static final NightHours standard = NightHours(
    start: minutesOfDay(22, 30),
    end: minutesOfDay(6, 45),
  );

  /// De 23:00 a 8:00: empieza y termina más tarde que [standard].
  static final NightHours later = NightHours(
    start: minutesOfDay(23),
    end: minutesOfDay(8),
  );

  /// De 1:00 a 2:00: no cruza la medianoche.
  static final NightHours sameDay = NightHours(
    start: minutesOfDay(1),
    end: minutesOfDay(2),
  );

  /// Los minutos desde medianoche de las [hour]:[minute].
  static int minutesOfDay(int hour, [int minute = 0]) =>
      hour * Duration.minutesPerHour + minute;
}
