import 'package:wall_clock/wall_clock.dart';

import '../../i18n/strings.g.dart';
import '../common/agenda_format.dart';
import 'agenda_edit_cubit.dart';

/// Los textos de cuándo avisará lo que se edita.
abstract final class AgendaForecastText {
  static AgendaTranslations$agenda$note$es get _strings =>
      agendaStrings.agenda.note;

  /// «Avisará hoy, en 6 h 26 min», «Avisará el viernes a las 14:00» o «Saldrá
  /// en la pantalla, sin sonido». [short], sin «hoy», para la cabecera.
  static String of(
    AgendaForecast forecast, {
    required DateTime minute,
    required DateTime today,
    required WallClock wallClock,
    bool short = false,
  }) {
    switch (forecast) {
      case ForecastPast():
        return _strings.past;
      case ForecastNoAlert():
        return _strings.none;
      case ForecastAlertPast():
        return _strings.alertPast;
      case ForecastRings(isSilent: true):
        return _strings.silent;
      case ForecastRings(:final DateTime at):
        final String day = AgendaFormat.dayInSentence(
          wallClock.toLocal(at),
          today,
        );
        final String remaining = AgendaFormat.duration(at.difference(minute));
        if (day != agendaStrings.agenda.sentenceDay.today) {
          return _strings.other(
            day: day,
            at: AgendaFormat.at(AgendaFormat.localTime(at, wallClock)),
          );
        }
        return short
            ? _strings.header(remaining: remaining)
            : _strings.today(remaining: remaining);
    }
  }
}
