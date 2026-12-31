import 'package:agenda_domain/agenda_domain.dart';
import 'package:clock_contract/clock_contract.dart';
import 'package:equatable/equatable.dart';

/// Un aviso abierto: a pantalla completa hasta que alguien responde o pasa su
/// minuto.
class OpenAlert extends Equatable {
  const OpenAlert({
    required this.occurrence,
    required this.ringAt,
    required this.since,
    required this.soundAt,
    required this.sounds,
    required this.isSilent,
    this.isHeld = false,
  });

  final AgendaOccurrence occurrence;

  /// Cuándo tocaba avisar, en UTC.
  final DateTime ringAt;

  /// Desde cuándo cuenta su minuto.
  final DateTime since;

  /// Para cuándo se programó el sonido que lo acompaña: [ringAt], o después si
  /// tuvo que esperar a otro aviso.
  final DateTime soundAt;

  /// Si suena ahora: ni [isSilent] ni callado mientras alguien responde.
  final bool sounds;

  /// Si no sonó nunca: de noche, salvo que se pida.
  final bool isSilent;

  /// Si espera, sin sonar, a que se cierre un aviso más importante.
  final bool isHeld;

  AgendaItem get item => occurrence.item;

  /// Identifica el aviso para las pantallas.
  String get id => '${item.id}@${ringAt.toIso8601String()}';

  OpenAlert copyWith({
    DateTime? since,
    DateTime? soundAt,
    bool? sounds,
    bool? isHeld,
  }) => OpenAlert(
    occurrence: occurrence,
    ringAt: ringAt,
    since: since ?? this.since,
    soundAt: soundAt ?? this.soundAt,
    sounds: sounds ?? this.sounds,
    isSilent: isSilent,
    isHeld: isHeld ?? this.isHeld,
  );

  @override
  List<Object?> get props => <Object?>[
    occurrence,
    ringAt,
    since,
    soundAt,
    sounds,
    isSilent,
    isHeld,
  ];
}

enum RecentKind { done, deleted }

/// Algo recién hecho o borrado, que aún se puede deshacer.
class RecentChange extends Equatable {
  const RecentChange({
    required this.previous,
    required this.occurrence,
    required this.kind,
    required this.at,
    required this.wasPending,
  });

  /// Cómo estaba antes: deshacer es volver a guardarlo.
  final AgendaEntry previous;

  /// La vez que se hizo o se borró, para su fila.
  final AgendaOccurrence occurrence;
  final RecentKind kind;

  /// En UTC.
  final DateTime at;

  /// Si estaba en «Sin hacer», donde sigue su fila.
  final bool wasPending;

  @override
  List<Object?> get props => <Object?>[
    previous,
    occurrence,
    kind,
    at,
    wasPending,
  ];
}

/// La agenda en un instante, para las pantallas y el reloj.
class AgendaBoard extends Equatable {
  const AgendaBoard({
    required this.minute,
    required this.today,
    this.entries = const <AgendaEntry>[],
    this.list = const AgendaList(
      pending: <AgendaOccurrence>[],
      days: <AgendaDay>[],
    ),
    this.alerts = const <OpenAlert>[],
    this.recent = const <RecentChange>[],
    this.nightHours,
  });

  /// El minuto en curso, en UTC: la agenda no necesita más detalle, y así no
  /// cambia cada segundo.
  final DateTime minute;

  /// Hoy, como día de calendario.
  final DateTime today;
  final List<AgendaEntry> entries;
  final AgendaList list;

  /// Los avisos abiertos, del más antiguo al más nuevo.
  final List<OpenAlert> alerts;
  final List<RecentChange> recent;

  /// El horario de noche; `null` si nadie lo publica.
  final NightHours? nightHours;

  /// Los avisos que se ven: los que no esperan a otro.
  List<OpenAlert> get visibleAlerts => <OpenAlert>[
    for (final OpenAlert alert in alerts)
      if (!alert.isHeld) alert,
  ];

  /// Lo pendiente que no está pospuesto.
  List<AgendaOccurrence> get unsnoozedPending => <AgendaOccurrence>[
    for (final AgendaOccurrence occurrence in list.pending)
      if (snoozedUntil(occurrence) == null) occurrence,
  ];

  /// Hasta cuándo está pospuesta [occurrence], pendiente; `null` si no lo está.
  DateTime? snoozedUntil(AgendaOccurrence occurrence) {
    final AgendaEntry? entry = entryOf(occurrence.item.id);
    final DateTime? until = entry?.snoozedUntil;
    return until != null &&
            entry?.snoozedDay == occurrence.day &&
            until.isAfter(minute)
        ? until
        : null;
  }

  /// Lo de hoy que aún no ha pasado.
  List<AgendaOccurrence> get todayOccurrences =>
      list.days.isNotEmpty && list.days.first.day == today
      ? list.days.first.occurrences
      : const <AgendaOccurrence>[];

  AgendaEntry? entryOf(String itemId) {
    for (final AgendaEntry entry in entries) {
      if (entry.item.id == itemId) {
        return entry;
      }
    }
    return null;
  }

  @override
  List<Object?> get props => <Object?>[
    minute,
    today,
    entries,
    list,
    alerts,
    recent,
    nightHours,
  ];
}
