import 'package:core_utils/core_utils.dart';
import 'package:equatable/equatable.dart';

/// Cada cuánto se repite algo de la agenda, contando desde su primer día. Sin
/// fecha de fin. Los días son días de calendario (`CalendarDay`).
sealed class AgendaRepeat extends Equatable {
  const AgendaRepeat();

  /// Entre dos aniversarios hay como mucho estos días; los demás se repiten
  /// antes.
  static const int _maxDaysBetweenTurns = 366;

  /// Si toca en [day], que no es anterior a [firstDay].
  bool _matches(DateTime day, DateTime firstDay);

  /// El primer día que toca en [day] o después, sin bajar de [firstDay];
  /// `null` si no queda ninguno (solo cuando no se repite).
  DateTime? onOrAfter(DateTime day, {required DateTime firstDay}) {
    final DateTime from = day.isBefore(firstDay) ? firstDay : day;
    for (int offset = 0; offset <= _maxDaysBetweenTurns; offset++) {
      final DateTime candidate = DateTime.utc(
        from.year,
        from.month,
        from.day + offset,
      );
      if (_matches(candidate, firstDay)) {
        return candidate;
      }
    }
    return null;
  }

  /// El último día que toca en [day] o antes; `null` si es anterior a
  /// [firstDay] o a la primera vez.
  DateTime? onOrBefore(DateTime day, {required DateTime firstDay}) {
    for (int offset = 0; offset <= _maxDaysBetweenTurns; offset++) {
      final DateTime candidate = DateTime.utc(
        day.year,
        day.month,
        day.day - offset,
      );
      if (candidate.isBefore(firstDay)) {
        return null;
      }
      if (_matches(candidate, firstDay)) {
        return candidate;
      }
    }
    // Sin repetición y con el primer día hace más de un año.
    return _matches(firstDay, firstDay) ? firstDay : null;
  }

  @override
  List<Object?> get props => <Object?>[];

  @override
  bool get stringify => true;
}

/// No se repite: solo el primer día.
class NeverRepeats extends AgendaRepeat {
  const NeverRepeats();

  @override
  bool _matches(DateTime day, DateTime firstDay) => day == firstDay;
}

/// Cada día.
class RepeatsDaily extends AgendaRepeat {
  const RepeatsDaily();

  @override
  bool _matches(DateTime day, DateTime firstDay) => true;
}

/// Ciertos días de la semana.
class RepeatsWeekly extends AgendaRepeat {
  /// [weekdays] va de `DateTime.monday` (1) a `DateTime.sunday` (7). Lanza
  /// [ArgumentError] si está vacío o trae otro valor.
  RepeatsWeekly(Set<int> weekdays)
    : weekdays = Set<int>.unmodifiable(weekdays) {
    if (weekdays.isEmpty) {
      throw ArgumentError.value(weekdays, 'weekdays', 'necesita algún día');
    }
    if (weekdays.any(
      (int day) => day < DateTime.monday || day > DateTime.sunday,
    )) {
      throw ArgumentError.value(
        weekdays,
        'weekdays',
        'van de 1 (lunes) a 7 (domingo)',
      );
    }
  }

  final Set<int> weekdays;

  @override
  bool _matches(DateTime day, DateTime firstDay) =>
      weekdays.contains(day.weekday);

  @override
  List<Object?> get props => <Object?>[weekdays];
}

/// Cada mes, el día del primero. En los meses más cortos, el último.
class RepeatsMonthly extends AgendaRepeat {
  const RepeatsMonthly();

  @override
  bool _matches(DateTime day, DateTime firstDay) =>
      day.day == _dayInMonth(day, firstDay.day);
}

/// Cada año, en la fecha del primero. El 29 de febrero pasa al 28 en los años
/// no bisiestos.
class RepeatsYearly extends AgendaRepeat {
  const RepeatsYearly();

  @override
  bool _matches(DateTime day, DateTime firstDay) =>
      day.month == firstDay.month && day.day == _dayInMonth(day, firstDay.day);
}

/// [wanted], o el último día del mes de [day] si ese mes no llega.
int _dayInMonth(DateTime day, int wanted) {
  final int lastDay = CalendarDay.of(
    DateTime.utc(day.year, day.month + 1, 0),
  ).day;
  return wanted < lastDay ? wanted : lastDay;
}
