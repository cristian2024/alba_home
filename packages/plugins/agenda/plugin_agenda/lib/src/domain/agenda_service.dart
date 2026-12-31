import 'dart:async';

import 'package:agenda_domain/agenda_domain.dart';
import 'package:clock_contract/clock_contract.dart';
import 'package:core_alarm_scheduler/core_alarm_scheduler.dart';
import 'package:core_utils/core_utils.dart';
import 'package:wall_clock/wall_clock.dart';

import 'agenda_board.dart';
import 'agenda_schedule_ids.dart';
import 'agenda_sound.dart';

/// Textos de la notificación del sistema de un aviso, ya traducidos. Los pone
/// la capa de presentación.
typedef AgendaNotificationTexts =
    ({String title, String? body, String? stop}) Function(
      AgendaOccurrence occurrence,
      DateTime at,
    );

/// Mantiene la agenda al día: qué hay pendiente, qué viene, qué avisos están
/// abiertos y qué está programado para sonar.
///
/// - **Avisos.** Al llegar la hora de uno, se abre durante [alertLength]. Si
///   nadie responde se cierra solo; un recordatorio queda pendiente.
/// - **Sonido.** Lo pone el `AlarmScheduler`, que suena aunque la app muera. De
///   noche no se programa, salvo que el elemento lo pida: solo sale la
///   pantalla.
/// - **Espera.** Mientras suena algo de otro plugin (la alarma, un
///   temporizador) o lo pide [setHeld], los avisos esperan sin sonar; su minuto
///   empieza cuando se cierra el otro.
/// - **Notificación.** Su botón vale por «Hecho» o «Entendido». Que un aviso
///   deje de sonar porque lo calla la agenda no marca nada.
/// - **Limpieza.** Borra lo que ya no tiene nada pendiente ni por venir.
class AgendaService {
  AgendaService({
    required AgendaRepository repository,
    required AlarmScheduler scheduler,
    required Clock clock,
    required WallClock wallClock,
    required AgendaNotificationTexts texts,
    NightHoursQuery? nightHours,
  }) : _repository = repository,
       _scheduler = scheduler,
       _clock = clock,
       _wallClock = wallClock,
       _texts = texts,
       _nightHoursQuery = nightHours,
       _cursor = clock.nowUtc() {
    _current = _board(clock.nowUtc());
  }

  /// Lo que dura un aviso, y su sonido, si nadie responde.
  static const Duration alertLength = Duration(minutes: 1);

  /// Lo que dura «Deshacer».
  static const Duration undoWindow = Duration(seconds: 5);

  final AgendaRepository _repository;
  final AlarmScheduler _scheduler;
  final Clock _clock;
  final WallClock _wallClock;
  final AgendaNotificationTexts _texts;
  final NightHoursQuery? _nightHoursQuery;
  final StreamController<AgendaBoard> _changes =
      StreamController<AgendaBoard>.broadcast();
  final List<StreamSubscription<Object?>> _subscriptions =
      <StreamSubscription<Object?>>[];

  List<AgendaEntry> _entries = const <AgendaEntry>[];
  List<OpenAlert> _alerts = const <OpenAlert>[];
  List<RecentChange> _recent = const <RecentChange>[];
  NightHours? _nightHours;

  /// Hasta cuándo se han abierto los avisos que tocaban.
  DateTime _cursor;

  /// Lo que suena ahora de la agenda, por id programado, y si suena algo de
  /// otro.
  Set<String> _ringing = <String>{};
  bool _othersRing = false;
  bool _heldOutside = false;

  /// Lo que calla la agenda: dejará de sonar sin que nadie haya respondido.
  final Set<String> _silenced = <String>{};

  /// La sincronización en curso.
  Future<void>? _running;
  bool _syncAgain = false;
  bool _disposed = false;
  late AgendaBoard _current;

  AgendaBoard get current => _current;

  /// Cada cambio de [current].
  Stream<AgendaBoard> get changes => _changes.stream;

  bool get _isHeld => _othersRing || _heldOutside;

  /// Lee lo guardado, deja programado lo que toca y se suscribe a los cambios.
  /// Un aviso de hace menos de [alertLength] se abre: puede ser el que ha
  /// abierto la app. Sin `first` sobre los streams: en testWidgets la
  /// cancelación no termina.
  Future<void> start() async {
    _cursor = _clock.nowUtc().subtract(alertLength);
    _entries = await _repository.getEntries();
    // Antes de programar nada: sin el horario, algo de noche sonaría.
    await _watchNightHours();
    tick();
    await _sync();
    _subscriptions
      ..add(_repository.watchEntries().listen(_onEntries))
      ..add(_scheduler.watchRinging().listen(_onRinging));
  }

  /// Sigue el horario de noche; termina con el primero.
  Future<void> _watchNightHours() async {
    final NightHoursQuery? query = _nightHoursQuery;
    if (query == null) {
      return;
    }
    final Completer<void> first = Completer<void>();
    _subscriptions.add(
      query.watchNightHours().listen((NightHours hours) {
        _nightHours = hours;
        if (first.isCompleted) {
          _refresh();
        } else {
          first.complete();
        }
      }),
    );
    await first.future;
  }

  /// Pone todo a la hora de ahora: abre y cierra avisos y caducan los
  /// «Deshacer».
  void tick() {
    final DateTime now = _clock.nowUtc();
    _openDue(now);
    _alerts = <OpenAlert>[
      for (final OpenAlert alert in _alerts)
        if (alert.isHeld || now.difference(alert.since) < alertLength) alert,
    ];
    _refresh();
  }

  /// Si otro aviso más importante ocupa la pantalla (p. ej. la batería
  /// crítica, que no suena). La alarma y los temporizadores se ven solos.
  void setHeld(bool held) {
    _heldOutside = held;
    _updateHeld();
  }

  /// Marca como hecha la vez de [day]. Se puede deshacer unos segundos.
  Future<void> done(String itemId, DateTime day) async {
    final AgendaEntry? entry = await _repository.getEntry(itemId);
    if (entry == null) {
      return;
    }
    _remember(entry, day, RecentKind.done);
    await _repository.saveEntries(<AgendaEntry>[entry.done(day)]);
  }

  /// Pospone la vez de [day] de un recordatorio.
  Future<void> snooze(String itemId, DateTime day, AgendaSnooze snooze) async {
    final AgendaEntry? entry = await _repository.getEntry(itemId);
    if (entry != null) {
      final DateTime until = snooze.until(
        entry.item,
        _clock.nowUtc(),
        _wallClock,
      );
      await _repository.saveEntries(<AgendaEntry>[
        entry.snoozed(day, until: until),
      ]);
    }
  }

  /// «Recordar al empezar»: vuelve a avisar de ese evento cuando empiece.
  Future<void> remindAtStart(OpenAlert alert) async {
    final AgendaEntry? entry = await _repository.getEntry(alert.item.id);
    final AgendaOccurrence occurrence = alert.occurrence;
    if (entry != null && occurrence.startAlertAt.isAfter(_clock.nowUtc())) {
      await _repository.saveEntries(<AgendaEntry>[
        entry.snoozed(occurrence.day, until: occurrence.startAlertAt),
      ]);
    }
    close(alert.id);
  }

  /// La respuesta principal: «Hecho» en un recordatorio y «Entendido» en un
  /// evento.
  Future<void> respond(OpenAlert alert) async {
    close(alert.id);
    if (alert.item.isReminder) {
      await done(alert.item.id, alert.occurrence.day);
    }
  }

  /// Cierra el aviso [alertId] y su sonido.
  void close(String alertId) {
    _alerts = _alerts.where((OpenAlert alert) => alert.id != alertId).toList();
    _refresh();
  }

  /// Alguien está respondiendo a [alertId] (eligiendo cuánto posponerlo): se
  /// calla y su minuto empieza otra vez.
  void attend(String alertId) {
    final DateTime now = _clock.nowUtc();
    _alerts = <OpenAlert>[
      for (final OpenAlert alert in _alerts)
        alert.id == alertId ? alert.copyWith(since: now, sounds: false) : alert,
    ];
    _refresh();
  }

  /// Borra [itemId] entero, o solo la vez de [day] si [onlyDay]. Se puede
  /// deshacer unos segundos.
  Future<void> delete(
    String itemId,
    DateTime day, {
    bool onlyDay = false,
  }) async {
    final AgendaEntry? entry = await _repository.getEntry(itemId);
    if (entry == null) {
      return;
    }
    _remember(entry, day, RecentKind.deleted);
    if (onlyDay) {
      final DateTime now = _clock.nowUtc();
      await _repository.saveEntries(<AgendaEntry>[
        AgendaChanges.withoutDay(entry, day, now: now, wallClock: _wallClock),
      ]);
    } else {
      await _repository.deleteEntry(itemId);
    }
  }

  /// Vuelve a dejar [change] como estaba.
  Future<void> undo(RecentChange change) async {
    _recent = _recent.where((RecentChange other) => other != change).toList();
    await _repository.saveEntries(<AgendaEntry>[change.previous]);
    _refresh();
  }

  void _remember(AgendaEntry entry, DateTime day, RecentKind kind) {
    final DateTime now = _clock.nowUtc();
    _recent = <RecentChange>[
      // Deshacer el anterior de la misma serie desharía también este.
      for (final RecentChange change in _recent)
        if (change.previous.item.id != entry.item.id) change,
      RecentChange(
        previous: entry,
        occurrence: AgendaOccurrence.on(day, entry.item, _wallClock),
        kind: kind,
        at: now,
        wasPending: entry.pending(now, _wallClock)?.day == day,
      ),
    ];
  }

  void _onEntries(List<AgendaEntry> entries) {
    _entries = entries;
    final DateTime now = _clock.nowUtc();
    _alerts = _alerts
        .where((OpenAlert alert) => _isStillOpen(alert, now))
        .toList();
    _refresh();
  }

  /// Si, con lo guardado ahora, [alert] sigue sin respuesta.
  bool _isStillOpen(OpenAlert alert, DateTime now) {
    final AgendaEntry? entry = _entryOf(alert.item.id);
    final DateTime day = alert.occurrence.day;
    if (entry == null ||
        !entry.item.hasSameScheduleAs(alert.item) ||
        entry.item.skippedDays.contains(day)) {
      return false;
    }
    final DateTime? until = entry.snoozedUntil;
    final bool isSnoozed =
        entry.snoozedDay == day && until != null && until.isAfter(now);
    return !isSnoozed &&
        (!entry.item.isReminder || entry.pending(now, _wallClock)?.day == day);
  }

  AgendaEntry? _entryOf(String itemId) {
    for (final AgendaEntry entry in _entries) {
      if (entry.item.id == itemId) {
        return entry;
      }
    }
    return null;
  }

  void _openDue(DateTime now) {
    for (final AgendaEntry entry in _entries) {
      AgendaRing? due;
      AgendaRing? ring = entry.nextRing(_cursor, _wallClock);
      while (ring != null && !ring.at.isAfter(now)) {
        due = ring;
        ring = entry.nextRing(ring.at, _wallClock);
      }
      if (due != null && now.difference(due.at) < alertLength) {
        _open(due, now);
      }
    }
    if (now.isAfter(_cursor)) {
      _cursor = now;
    }
  }

  void _open(AgendaRing ring, DateTime now) {
    final String itemId = ring.occurrence.item.id;
    final bool sounds = _soundsAt(ring.occurrence.item, ring.at);
    if (_alerts.any(
      (OpenAlert alert) => alert.item.id == itemId && alert.ringAt == ring.at,
    )) {
      return;
    }
    _alerts = <OpenAlert>[
      // El segundo aviso de lo mismo sustituye al primero.
      for (final OpenAlert alert in _alerts)
        if (alert.item.id != itemId ||
            alert.occurrence.day != ring.occurrence.day)
          alert,
      OpenAlert(
        occurrence: ring.occurrence,
        ringAt: ring.at,
        since: now,
        soundAt: ring.at,
        sounds: sounds,
        isSilent: !sounds,
        isHeld: _isHeld,
      ),
    ];
  }

  /// Si un aviso de [item] a las [at] suena.
  bool _soundsAt(AgendaItem item, DateTime at) {
    final DateTime local = _wallClock.toLocal(at);
    final bool isNight =
        _nightHours?.includes(
          AgendaTime(local.hour, local.minute).minutesOfDay,
        ) ??
        false;
    return !isNight || item.soundsAtNight;
  }

  void _onRinging(List<ScheduledAlarm> alarms) {
    final Set<String> ringing = <String>{
      for (final ScheduledAlarm alarm in alarms)
        if (AgendaScheduleIds.isOurs(alarm.id)) alarm.id,
    };
    final Set<String> stopped = _ringing.difference(ringing);
    _ringing = ringing;
    _othersRing = alarms.length > ringing.length;
    for (final ScheduledAlarm alarm in alarms) {
      if (ringing.contains(alarm.id)) {
        _openRinging(alarm);
      }
    }
    for (final String id in stopped) {
      if (_silenced.remove(id)) {
        continue;
      }
      for (final OpenAlert alert in _alerts) {
        if (_soundIdOf(alert) == id) {
          unawaited(respond(alert));
          break;
        }
      }
    }
    _updateHeld();
  }

  /// Abre el aviso de algo que ya suena, aunque el tic no haya llegado aún.
  void _openRinging(ScheduledAlarm alarm) {
    if (_silenced.contains(alarm.id) ||
        _alerts.any((OpenAlert alert) => _soundIdOf(alert) == alarm.id)) {
      return;
    }
    final AgendaRing? ring = _entryOf(
      AgendaScheduleIds.itemIdOf(alarm.id),
    )?.nextRing(alarm.at.subtract(const Duration(microseconds: 1)), _wallClock);
    if (ring != null && ring.at == alarm.at) {
      _open(ring, _clock.nowUtc());
    }
  }

  void _updateHeld() {
    final DateTime now = _clock.nowUtc();
    final bool held = _isHeld;
    _alerts = <OpenAlert>[
      for (final OpenAlert alert in _alerts)
        if (alert.isHeld == held)
          alert
        else if (held)
          alert.copyWith(isHeld: true)
        else
          // Sale ahora: su minuto y su sonido empiezan de nuevo.
          alert.copyWith(
            isHeld: false,
            since: now,
            soundAt: now.add(const Duration(seconds: 1)),
          ),
    ];
    _refresh();
  }

  String _soundIdOf(OpenAlert alert) =>
      AgendaScheduleIds.of(alert.item.id, alert.soundAt);

  AgendaBoard _board(DateTime now) => AgendaBoard(
    minute: DateTime.fromMillisecondsSinceEpoch(
      now.millisecondsSinceEpoch -
          now.millisecondsSinceEpoch % Duration.millisecondsPerMinute,
      isUtc: true,
    ),
    today: CalendarDay.of(_wallClock.toLocal(now)),
    entries: _entries,
    list: AgendaList.of(_entries, now: now, wallClock: _wallClock),
    alerts: _alerts,
    recent: _recent,
    nightHours: _nightHours,
  );

  void _refresh() {
    if (_disposed) {
      return;
    }
    final DateTime now = _clock.nowUtc();
    _recent = <RecentChange>[
      for (final RecentChange change in _recent)
        if (now.difference(change.at) < undoWindow) change,
    ];
    final AgendaBoard next = _board(now);
    if (next == _current) {
      return;
    }
    _current = next;
    _changes.add(next);
    unawaited(_sync());
  }

  /// Pone lo programado en Android de acuerdo con la agenda y borra lo que ya
  /// pasó. De una en una: si algo cambia mientras tanto, se repite al acabar, y
  /// quien la pidió espera también a esa vez.
  Future<void> _sync() {
    final Future<void>? running = _running;
    if (running != null) {
      _syncAgain = true;
      return running;
    }
    return _running = _syncUntilDone();
  }

  Future<void> _syncUntilDone() async {
    try {
      do {
        _syncAgain = false;
        await _syncOnce();
      } while (_syncAgain && !_disposed);
    } finally {
      _running = null;
    }
  }

  Future<void> _syncOnce() async {
    final DateTime now = _clock.nowUtc();
    final Map<String, ScheduledAlarm> wanted = <String, ScheduledAlarm>{};
    void want(AgendaOccurrence occurrence, DateTime at) {
      final String id = AgendaScheduleIds.of(occurrence.item.id, at);
      final ({String title, String? body, String? stop}) text = _texts(
        occurrence,
        at,
      );
      wanted[id] = ScheduledAlarm(
        id: id,
        at: at,
        title: text.title,
        body: text.body,
        stopLabel: text.stop,
        soundAsset: AgendaSound.asset,
        vibrate: false,
      );
    }

    /// Lo que suena, o está a punto, con su aviso abierto.
    final Set<String> sounding = <String>{};
    for (final OpenAlert alert in _alerts) {
      if (alert.sounds && !alert.isHeld) {
        sounding.add(_soundIdOf(alert));
        if (alert.soundAt.isAfter(now)) {
          want(alert.occurrence, alert.soundAt);
        }
      }
    }
    for (final AgendaEntry entry in _entries) {
      final AgendaRing? ring = entry.nextRing(now, _wallClock);
      if (ring != null && _soundsAt(entry.item, ring.at)) {
        want(ring.occurrence, ring.at);
      }
    }
    for (final String id in _ringing.difference(sounding).toList()) {
      if (!wanted.containsKey(id)) {
        _silenced.add(id);
        await _scheduler.stop(id);
      }
    }
    final Map<String, ScheduledAlarm> scheduled = <String, ScheduledAlarm>{
      for (final ScheduledAlarm alarm in await _scheduler.scheduled())
        if (AgendaScheduleIds.isOurs(alarm.id)) alarm.id: alarm,
    };
    for (final String id in scheduled.keys) {
      if (!wanted.containsKey(id) && !sounding.contains(id)) {
        await _scheduler.cancel(id);
      }
    }
    for (final ScheduledAlarm alarm in wanted.values) {
      if (scheduled[alarm.id] != alarm &&
          !_ringing.contains(alarm.id) &&
          alarm.at.isAfter(_clock.nowUtc())) {
        await _scheduler.schedule(alarm);
      }
    }
    for (final AgendaEntry entry in _entries.toList()) {
      final bool hasAlert = _alerts.any(
        (OpenAlert alert) => alert.item.id == entry.item.id,
      );
      if (!hasAlert && entry.isOver(now, _wallClock)) {
        // Lo guardado puede ser más nuevo que [_entries]: «Deshacer» lo repone.
        final AgendaEntry? stored = await _repository.getEntry(entry.item.id);
        if (stored != null && stored.isOver(now, _wallClock)) {
          await _repository.deleteEntry(entry.item.id);
        }
      }
    }
  }

  /// Vuelve a escribir las notificaciones programadas (p. ej. al cambiar de
  /// idioma).
  Future<void> refreshTexts() => _sync();

  /// Sin esperar a las cancelaciones: con el reloj simulado de testWidgets no
  /// terminan.
  void dispose() {
    _disposed = true;
    for (final StreamSubscription<Object?> subscription in _subscriptions) {
      unawaited(subscription.cancel());
    }
    _subscriptions.clear();
    unawaited(_changes.close());
  }
}
