import 'package:equatable/equatable.dart';

import 'time_format.dart';
import 'time_text.dart';

/// Escribe las horas del día con un [TimeFormat] y los textos de «a. m.» y
/// «p. m.» del idioma actual.
class TimeFormatter extends Equatable {
  const TimeFormatter({required this.format, this.am = 'AM', this.pm = 'PM'});

  /// Con 24 horas, lo de siempre.
  static const TimeFormatter hours24 = TimeFormatter(
    format: TimeFormat.hours24,
  );

  /// Las horas de medio día.
  static const int hoursPerHalfDay = Duration.hoursPerDay ~/ 2;

  /// La hora que en español va en singular: «a la 1:30».
  static const int singularHour = 1;

  final TimeFormat format;
  final String am;
  final String pm;

  bool get uses12Hours => format == TimeFormat.hours12;

  static bool isPm(int hour) => hour >= hoursPerHalfDay;

  /// La misma hora en la otra mitad del día: las 6 → las 18, y al revés.
  static int otherHalf(int hour) =>
      (hour + hoursPerHalfDay) % Duration.hoursPerDay;

  /// El número con el que se dice [hour] (de 0 a 23): con 12 horas, las 0 y
  /// las 12 son «12».
  int hourNumber(int hour) {
    if (!uses12Hours) {
      return hour;
    }
    final int number = hour % hoursPerHalfDay;
    return number == 0 ? hoursPerHalfDay : number;
  }

  /// Si [hour] se dice en singular: la 1:30.
  bool isSingular(int hour) => hourNumber(hour) == singularHour;

  /// «a. m.» o «p. m.»; `null` con 24 horas.
  String? periodOf(int hour) => !uses12Hours
      ? null
      : isPm(hour)
      ? pm
      : am;

  /// La hora en partes. Con [padded] las cifras llevan cero delante («06:30»),
  /// pero solo con 24 horas.
  TimeText time(int hour, int minute, {bool padded = false}) {
    final String number = '${hourNumber(hour)}';
    return TimeText(
      '${padded && !uses12Hours ? _two(number) : number}:${_two('$minute')}',
      periodOf(hour),
    );
  }

  /// La hora seguida, para los textos: «18:30», «6:30 p. m.».
  String text(int hour, int minute) => time(hour, minute).full;

  /// Separa las cifras y el periodo de una hora escrita con [text]. Lo que no
  /// es una hora («18 %») vuelve igual.
  TimeText split(String text) {
    for (final String period in <String>[am, pm]) {
      final String ending = '${TimeText.separator}$period';
      if (uses12Hours && text.endsWith(ending)) {
        return TimeText(text.substring(0, text.length - ending.length), period);
      }
    }
    return TimeText(text);
  }

  static String _two(String number) => number.padLeft(2, '0');

  @override
  List<Object?> get props => <Object?>[format, am, pm];

  @override
  bool get stringify => true;
}
