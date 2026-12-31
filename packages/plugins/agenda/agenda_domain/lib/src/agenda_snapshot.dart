import 'dart:convert';

import 'package:core_utils/core_utils.dart';

import 'agenda_item.dart';
import 'agenda_repeat.dart';
import 'agenda_time.dart';

/// Por qué no se puede leer una copia.
sealed class AgendaSnapshotException implements Exception {
  const AgendaSnapshotException();
}

/// No es una copia de la agenda, o está dañada.
class InvalidAgendaSnapshotException extends AgendaSnapshotException {
  const InvalidAgendaSnapshotException();

  @override
  String toString() => 'InvalidAgendaSnapshotException';
}

/// La hizo una versión más nueva: hay que actualizar la app que la lee.
class NewerAgendaSnapshotException extends AgendaSnapshotException {
  const NewerAgendaSnapshotException(this.version);

  final int version;

  @override
  String toString() => 'NewerAgendaSnapshotException($version)';
}

/// Convierte un recordatorio o un evento en un texto corto para pasarlo a otra
/// app (cabe en un QR), y al revés. Es una copia: después cada app va por su
/// lado. No lleva si está hecho o pospuesto.
abstract final class AgendaSnapshot {
  /// Versión del formato. Sube solo si una app antigua lo leería mal.
  static const int version = 1;

  static String encode(AgendaItem item) => jsonEncode(<String, Object?>{
    _Keys.version: version,
    _Keys.origin: item.originId,
    _Keys.revision: item.revision,
    _Keys.kind: item.kind.name,
    _Keys.name: item.name,
    _Keys.firstDay: _encodeDay(item.firstDay),
    _Keys.time: ?item.time?.toString(),
    _Keys.endTime: ?item.endTime?.toString(),
    _Keys.repeat: ?_encodeRepeat(item.repeat),
    if (!item.isReminder) _Keys.alert: item.alert.name,
    if (item.soundsAtNight) _Keys.night: true,
    if (item.skippedDays.isNotEmpty)
      _Keys.skipped: item.skippedDays.map(_encodeDay).toList(),
  });

  /// Lee [text] como un elemento nuevo de id [id], que recuerda su origen.
  /// Lanza una [AgendaSnapshotException] si no puede.
  static AgendaItem decode(String text, {required String id}) {
    final Object? json;
    try {
      json = jsonDecode(text);
    } on FormatException {
      throw const InvalidAgendaSnapshotException();
    }
    if (json is! Map<String, Object?>) {
      throw const InvalidAgendaSnapshotException();
    }
    final Object? found = json[_Keys.version];
    if (found is! int || found < 1) {
      throw const InvalidAgendaSnapshotException();
    }
    if (found > version) {
      throw NewerAgendaSnapshotException(found);
    }
    try {
      return _decodeItem(json, id: id);
    } on FormatException {
      throw const InvalidAgendaSnapshotException();
    } on ArgumentError {
      // Los valores que rechaza el dominio: una hora 25:00, un nombre vacío…
      throw const InvalidAgendaSnapshotException();
    }
  }

  static AgendaItem _decodeItem(
    Map<String, Object?> json, {
    required String id,
  }) {
    final AgendaKind kind = AgendaKind.values.byName(
      _read<String>(json, _Keys.kind),
    );
    final String name = _read<String>(json, _Keys.name);
    final String originId = _read<String>(json, _Keys.origin);
    final int revision = _read<int>(json, _Keys.revision);
    final DateTime firstDay = _decodeDay(_read<String>(json, _Keys.firstDay));
    final AgendaTime? time = _decodeTime(_read<String?>(json, _Keys.time));
    final AgendaTime? endTime = _decodeTime(
      _read<String?>(json, _Keys.endTime),
    );
    final AgendaRepeat repeat = _decodeRepeat(json[_Keys.repeat]);
    final bool soundsAtNight = _read<bool?>(json, _Keys.night) ?? false;
    final Set<DateTime> skippedDays = <DateTime>{
      for (final Object? day
          in _read<List<Object?>?>(json, _Keys.skipped) ?? const <Object?>[])
        _decodeDay(_as<String>(day)),
    };
    if (kind == AgendaKind.reminder) {
      return AgendaItem.reminder(
        id: id,
        originId: originId,
        revision: revision,
        name: name,
        firstDay: firstDay,
        time: time ?? (throw const FormatException('Falta la hora')),
        repeat: repeat,
        soundsAtNight: soundsAtNight,
        skippedDays: skippedDays,
      );
    }
    final AgendaAlert alert = AgendaAlert.values.byName(
      _read<String>(json, _Keys.alert),
    );
    if (time == null) {
      return AgendaItem.allDay(
        id: id,
        originId: originId,
        revision: revision,
        name: name,
        firstDay: firstDay,
        repeat: repeat,
        alert: alert,
        soundsAtNight: soundsAtNight,
        skippedDays: skippedDays,
      );
    }
    return AgendaItem.event(
      id: id,
      originId: originId,
      revision: revision,
      name: name,
      firstDay: firstDay,
      time: time,
      endTime: endTime ?? (throw const FormatException('Falta la hora de fin')),
      repeat: repeat,
      alert: alert,
      soundsAtNight: soundsAtNight,
      skippedDays: skippedDays,
    );
  }

  static String _encodeDay(DateTime day) =>
      day.toIso8601String().substring(0, _dayPattern.length);

  static DateTime _decodeDay(String text) {
    final DateTime day = CalendarDay.of(DateTime.parse(text));
    // `DateTime.parse` acepta un 31 de febrero y lo pasa a marzo.
    return _encodeDay(day) == text
        ? day
        : (throw FormatException('No es un día', text));
  }

  static AgendaTime? _decodeTime(String? text) {
    if (text == null) {
      return null;
    }
    final RegExpMatch? match = _timePattern.firstMatch(text);
    if (match == null) {
      throw FormatException('No es una hora', text);
    }
    return AgendaTime(int.parse(match.group(1)!), int.parse(match.group(2)!));
  }

  static Object? _encodeRepeat(AgendaRepeat repeat) => switch (repeat) {
    NeverRepeats() => null,
    RepeatsDaily() => _daily,
    RepeatsWeekly(:final Set<int> weekdays) => weekdays.toList()..sort(),
    RepeatsMonthly() => _monthly,
    RepeatsYearly() => _yearly,
  };

  static AgendaRepeat _decodeRepeat(Object? json) => switch (json) {
    null => const NeverRepeats(),
    _daily => const RepeatsDaily(),
    _monthly => const RepeatsMonthly(),
    _yearly => const RepeatsYearly(),
    final List<Object?> days => RepeatsWeekly(days.map(_as<int>).toSet()),
    _ => throw FormatException('Repetición desconocida: $json'),
  };

  static T _read<T>(Map<String, Object?> json, String key) => _as<T>(json[key]);

  static T _as<T>(Object? value) =>
      value is T ? value : (throw FormatException('Valor inesperado: $value'));

  static const String _daily = 'daily';
  static const String _monthly = 'monthly';
  static const String _yearly = 'yearly';
  static const String _dayPattern = 'yyyy-MM-dd';
  static final RegExp _timePattern = RegExp(r'^(\d{2}):(\d{2})$');
}

/// Las claves del formato. No se renombran: las leen otras apps.
abstract final class _Keys {
  static const String version = 'v';
  static const String origin = 'origin';
  static const String revision = 'rev';
  static const String kind = 'kind';
  static const String name = 'name';
  static const String firstDay = 'day';
  static const String time = 'time';
  static const String endTime = 'end';
  static const String repeat = 'repeat';
  static const String alert = 'alert';
  static const String night = 'night';
  static const String skipped = 'skipped';
}
