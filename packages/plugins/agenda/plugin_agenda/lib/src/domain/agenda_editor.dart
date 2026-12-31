import 'package:agenda_domain/agenda_domain.dart';
import 'package:core_utils/core_utils.dart';
import 'package:wall_clock/wall_clock.dart';

import 'agenda_draft.dart';

/// Guarda lo que se crea o se edita.
class AgendaEditor {
  const AgendaEditor(this._repository, this._ids, this._clock, this._wallClock);

  final AgendaRepository _repository;
  final IdGenerator _ids;
  final Clock _clock;
  final WallClock _wallClock;

  /// Crea [draft].
  Future<void> create(AgendaDraft draft) =>
      _repository.saveEntries(<AgendaEntry>[
        AgendaEntry(
          item: draft.toItem(_ids.newId()),
          scheduledFrom: _clock.nowUtc(),
        ),
      ]);

  /// Cambia [entry] entero por [draft], que se editó desde la vez de [day].
  Future<void> changeAll(AgendaEntry entry, DateTime day, AgendaDraft draft) =>
      _repository.saveEntries(
        _changedAll(entry, day, draft, detachedId: _ids.newId()),
      );

  /// Cambia solo la vez de [day].
  Future<void> changeOnlyDay(
    AgendaEntry entry,
    DateTime day,
    AgendaDraft draft,
  ) => _repository.saveEntries(
    AgendaChanges.onlyDay(
      entry,
      day,
      draft.toItem(_ids.newId(), repeat: const NeverRepeats()),
      now: _clock.nowUtc(),
      wallClock: _wallClock,
    ),
  );

  /// Cómo quedaría [draft] al guardarlo, para saber cuándo avisará y si aún
  /// sirve de algo. [entry] y [day], al editar.
  AgendaEntry preview(AgendaDraft draft, {AgendaEntry? entry, DateTime? day}) {
    if (entry == null || day == null) {
      return AgendaEntry(
        item: draft.toItem('-', placeholderName: '-'),
        scheduledFrom: _clock.nowUtc(),
      );
    }
    return _changedAll(entry, day, draft, detachedId: '-').first;
  }

  List<AgendaEntry> _changedAll(
    AgendaEntry entry,
    DateTime day,
    AgendaDraft draft, {
    required String detachedId,
  }) => AgendaChanges.all(
    entry,
    draft.toItem(
      entry.item.id,
      firstDay: _firstDay(entry.item, day, draft),
      placeholderName: '-',
    ),
    detachedId: detachedId,
    now: _clock.nowUtc(),
    wallClock: _wallClock,
  );

  /// Si ni el día ni la clase de repetición cambian, la serie conserva su
  /// primer día: una de cada día 31 editada en febrero sigue siendo del 31.
  static DateTime _firstDay(AgendaItem item, DateTime day, AgendaDraft draft) {
    final bool keepsAnchor =
        draft.day == day && draft.repeat.runtimeType == item.repeat.runtimeType;
    return keepsAnchor ? item.firstDay : draft.day;
  }
}
