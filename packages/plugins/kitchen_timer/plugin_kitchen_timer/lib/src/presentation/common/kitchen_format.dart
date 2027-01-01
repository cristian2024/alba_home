import 'package:kitchen_timer_domain/kitchen_timer_domain.dart';
import 'package:time_format/time_format.dart';
import 'package:wall_clock/wall_clock.dart';

import '../../i18n/strings.g.dart';

/// Género y número de un nombre en español, para concordar «lista», «listo»,
/// «listos»… En inglés todas las formas son iguales.
enum KitchenNameForm { masculine, feminine, masculinePlural, femininePlural }

/// Textos de la cocina a partir de los temporizadores.
abstract final class KitchenFormat {
  static TimeFormatter get _formatter =>
      TimeFormatCoordinator.instance.formatter;

  static KitchenTranslations$kitchen$es get _strings => kitchenStrings.kitchen;

  /// El nombre del temporizador, o «Temporizador» si no tiene.
  static String name(String name) =>
      name.trim().isEmpty ? _strings.defaultName : name.trim();

  /// Segundos que se muestran: redondea hacia arriba, como un temporizador
  /// de cocina (con 8:23,4 se ve «08:24»).
  static int _seconds(Duration remaining) =>
      (remaining.inMicroseconds + Duration.microsecondsPerSecond - 1) ~/
      Duration.microsecondsPerSecond;

  /// Cuenta atrás de las tarjetas y de la vista de uno: «08:24», «105:00».
  static String countdown(Duration remaining) {
    final int seconds = _seconds(remaining);
    return '${(seconds ~/ 60).toString().padLeft(2, '0')}:${(seconds % 60).toString().padLeft(2, '0')}';
  }

  /// Cuenta atrás de los bloques del reloj: «8:24», «1:05:00».
  static String compact(Duration remaining) {
    final int seconds = _seconds(remaining);
    final String secs = (seconds % 60).toString().padLeft(2, '0');
    if (seconds >= Duration.secondsPerHour) {
      final String minutes = (seconds ~/ 60 % 60).toString().padLeft(2, '0');
      return '${seconds ~/ Duration.secondsPerHour}:$minutes:$secs';
    }
    return '${seconds ~/ 60}:$secs';
  }

  /// Lectura natural para el lector de pantalla: «8 minutos y 24 segundos».
  static String spoken(Duration remaining) {
    final KitchenTranslations$kitchen$spoken$es spokenStrings = _strings.spoken;
    final int seconds = _seconds(remaining);
    final int hours = seconds ~/ Duration.secondsPerHour;
    final int minutes = seconds ~/ 60 % 60;
    if (hours > 0) {
      return spokenStrings.hoursMinutesSeconds(
        hours: hours,
        minutes: minutes,
        seconds: seconds % 60,
      );
    }
    if (minutes > 0) {
      return spokenStrings.minutesSeconds(
        minutes: minutes,
        seconds: seconds % 60,
      );
    }
    return spokenStrings.seconds(seconds: seconds);
  }

  /// Duración de un tiempo guardado o de un temporizador: «10 min»,
  /// «1 h 30 min», «4 min 30 s», «45 s».
  static String duration(Duration duration) {
    final KitchenTranslations$kitchen$duration$es durationStrings =
        _strings.duration;
    final int seconds = duration.inSeconds;
    final int hours = seconds ~/ Duration.secondsPerHour;
    final int minutes = seconds ~/ 60 % 60;
    if (hours > 0) {
      return durationStrings.hoursMinutes(hours: hours, minutes: minutes);
    }
    if (seconds % 60 == 0) {
      return durationStrings.minutes(minutes: minutes);
    }
    if (minutes == 0) {
      return durationStrings.seconds(seconds: seconds);
    }
    return durationStrings.minutesSeconds(
      minutes: minutes,
      seconds: seconds % 60,
    );
  }

  /// «Quedan 8 min» (con 8:24), «Quedan 15 min» (con 14:52) o «Queda menos
  /// de 1 min».
  static String left(Duration remaining) {
    final int minutes = (_seconds(remaining) / 60).round();
    return minutes == 0
        ? _strings.left.lessThanMinute
        : _strings.left.minutes(n: minutes);
  }

  /// La hora local de [utc] con su artículo: «las 13:42», «la 1:42 p. m.».
  static String clock(DateTime utc, WallClock wallClock) {
    final DateTime local = wallClock.toLocal(utc);
    return _clock(local.hour, local.minute);
  }

  /// Con su artículo, para las frases: «las 6:30», «la 1:30 p. m.».
  static String _clock(int hour, int minute) {
    final KitchenTranslations$kitchen$clockTime$es clockStrings =
        kitchenStrings.kitchen.clockTime;
    final String time = _formatter.text(hour, minute);
    return _formatter.isSingular(hour)
        ? clockStrings.oneOClock(time: time)
        : clockStrings.anyOther(time: time);
  }

  /// Cómo concuerda [name] en español: «Huevos» → plural, «Pasta» →
  /// femenino, «Arroz» → masculino. Sin nombre es «Temporizador».
  static KitchenNameForm formOf(String name) {
    final List<String> words = name.trim().toLowerCase().split(RegExp(r'\s+'));
    final String word = words.first;
    if (word.isEmpty) {
      return KitchenNameForm.masculine;
    }
    final bool plural = word.length > 2 && word.endsWith('s');
    final String stem = plural ? word.substring(0, word.length - 1) : word;
    final bool feminine = stem.endsWith('a');
    return switch ((plural, feminine)) {
      (true, true) => KitchenNameForm.femininePlural,
      (true, false) => KitchenNameForm.masculinePlural,
      (false, true) => KitchenNameForm.feminine,
      (false, false) => KitchenNameForm.masculine,
    };
  }

  /// «Lista», «Listos»… para el estado de una tarjeta terminada.
  static String ready(String name) {
    final KitchenTranslations$kitchen$ready$es readyStrings = _strings.ready;
    return switch (formOf(name)) {
      KitchenNameForm.masculine => readyStrings.masculine,
      KitchenNameForm.feminine => readyStrings.feminine,
      KitchenNameForm.masculinePlural => readyStrings.masculinePlural,
      KitchenNameForm.femininePlural => readyStrings.femininePlural,
    };
  }

  /// «Pasta lista», «Huevos listos», «Temporizador listo».
  static String readyTitle(String timerName) {
    final KitchenTranslations$kitchen$readyInSentence$es readyStrings =
        _strings.readyInSentence;
    final String ready = switch (formOf(timerName)) {
      KitchenNameForm.masculine => readyStrings.masculine,
      KitchenNameForm.feminine => readyStrings.feminine,
      KitchenNameForm.masculinePlural => readyStrings.masculinePlural,
      KitchenNameForm.femininePlural => readyStrings.femininePlural,
    };
    return _strings.finished.title(name: name(timerName), ready: ready);
  }

  /// «Detenida», «Detenidos»… para una tarjeta detenida.
  static String stopped(String name) {
    final KitchenTranslations$kitchen$stopped$es stoppedStrings =
        _strings.stopped;
    return switch (formOf(name)) {
      KitchenNameForm.masculine => stoppedStrings.masculine,
      KitchenNameForm.feminine => stoppedStrings.feminine,
      KitchenNameForm.masculinePlural => stoppedStrings.masculinePlural,
      KitchenNameForm.femininePlural => stoppedStrings.femininePlural,
    };
  }

  /// «Temporizador de 10 min · terminó a las 13:42».
  static String finishedMessage(KitchenTimer timer, WallClock wallClock) =>
      _strings.finished.message(
        duration: duration(timer.duration),
        time: clock(timer.endsAt!, wallClock),
      );

  /// «2 en marcha, 1 en pausa».
  static String summary({required int running, required int paused}) {
    final KitchenTranslations$kitchen$summary$es summaryStrings =
        _strings.summary;
    return <String>[
      if (running > 0) summaryStrings.running(n: running),
      if (paused > 0) summaryStrings.paused(n: paused),
    ].join(summaryStrings.separator);
  }

  /// «Dos listos» o «3 listos».
  static String finishedCount(int count) =>
      count == 2 ? _strings.finished.two : _strings.finished.many(n: count);

  /// Los tiempos guardados que se ponen la primera vez (05.1).
  static List<({String name, Duration duration})> get defaultSavedTimes {
    final KitchenTranslations$kitchen$saved$es savedStrings = _strings.saved;
    return <({String name, Duration duration})>[
      (name: savedStrings.pasta, duration: const Duration(minutes: 10)),
      (name: savedStrings.softEgg, duration: const Duration(minutes: 7)),
      (name: savedStrings.rice, duration: const Duration(minutes: 18)),
      (name: savedStrings.tea, duration: const Duration(minutes: 4)),
    ];
  }

  /// Sugerencias de nombre de 05.4.
  static List<String> get nameSuggestions {
    final KitchenTranslations$kitchen$nameScreen$suggestions$es suggestions =
        _strings.nameScreen.suggestions;
    return <String>[
      suggestions.pasta,
      suggestions.eggs,
      suggestions.rice,
      suggestions.oven,
    ];
  }
}
