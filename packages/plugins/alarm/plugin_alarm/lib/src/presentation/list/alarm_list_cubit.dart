import 'dart:async';

import 'package:alarm_contract/alarm_contract.dart';
import 'package:alarm_domain/alarm_domain.dart';
import 'package:bloc/bloc.dart';
import 'package:equatable/equatable.dart';

import '../../alarm_dependencies.dart';
import '../../domain/use_cases/alarm_use_cases.dart';

/// Una fila de la lista: una alarma o una recién eliminada.
typedef AlarmListItem = ({AlarmListEntry? entry, DeletedAlarm? deleted});

/// Estado de la lista de alarmas.
class AlarmListState extends Equatable {
  const AlarmListState({
    required this.now,
    this.entries = const <AlarmListEntry>[],
    this.deleted = const <DeletedAlarm>[],
    this.next,
    this.canRing = true,
    this.loaded = false,
  });

  /// Hora con la que se calculó todo, en UTC.
  final DateTime now;
  final List<AlarmListEntry> entries;

  /// Las recién eliminadas, que aún se pueden recuperar.
  final List<DeletedAlarm> deleted;
  final NextAlarm? next;

  /// Si Android deja sonar las alarmas (03.7).
  final bool canRing;
  final bool loaded;

  bool get isEmpty => entries.isEmpty && deleted.isEmpty;

  /// La lista por hora, con las eliminadas en el sitio que tenían.
  List<AlarmListItem> get items => deleted.fold(
    <AlarmListItem>[
      for (final AlarmListEntry entry in entries) (entry: entry, deleted: null),
    ],
    (List<AlarmListItem> items, DeletedAlarm deleted) {
      final int minute = _minuteOf(deleted.alarm);
      final int index = items.indexWhere(
        (AlarmListItem item) =>
            _minuteOf(item.entry?.alarm ?? item.deleted!.alarm) > minute,
      );
      return items..insert(index < 0 ? items.length : index, (
        entry: null,
        deleted: deleted,
      ));
    },
  );

  static int _minuteOf(Alarm alarm) =>
      alarm.time.hour * Duration.minutesPerHour + alarm.time.minute;

  @override
  List<Object?> get props => <Object?>[
    now,
    deleted,
    entries.map((AlarmListEntry e) => (e.alarm, e.nextRing)).toList(),
    next,
    canRing,
    loaded,
  ];
}

/// Sigue las alarmas, la próxima y el permiso, y recalcula «suena en…» cada
/// minuto.
class AlarmListCubit extends Cubit<AlarmListState> {
  AlarmListCubit(
    this._dependencies, {
    Duration tick = const Duration(minutes: 1),
  }) : super(AlarmListState(now: _dependencies.clock.nowUtc())) {
    _subscriptions
      ..add(
        _dependencies.repository.watchAlarms().listen((List<Alarm> alarms) {
          _alarms = alarms;
          _emit();
        }),
      )
      ..add(
        _dependencies.nextAlarm.watchNextAlarm().listen((NextAlarm? next) {
          _next = next;
          _emit();
        }),
      )
      ..add(
        _dependencies.nextAlarm.watchCanRing().listen((bool canRing) {
          _canRing = canRing;
          _emit();
        }),
      );
    _timer = Timer.periodic(tick, (Timer timer) => _emit());
  }

  final AlarmDependencies _dependencies;
  final List<StreamSubscription<Object?>> _subscriptions =
      <StreamSubscription<Object?>>[];
  late final Timer _timer;

  /// Quita la fila de «Deshacer» cuando se acaba su tiempo.
  Timer? _undoTimer;
  List<Alarm>? _alarms;
  NextAlarm? _next;
  bool _canRing = true;

  void _emit() {
    final List<Alarm>? alarms = _alarms;
    if (alarms == null || isClosed) {
      return;
    }
    final DateTime now = _dependencies.clock.nowUtc();
    final List<DeletedAlarm> deleted = <DeletedAlarm>[
      ..._dependencies.deleted
          .at(now)
          .where(
            (DeletedAlarm item) =>
                alarms.every((Alarm alarm) => alarm.id != item.alarm.id),
          ),
    ];
    _undoTimer?.cancel();
    _undoTimer = deleted.isEmpty
        ? null
        : Timer(deleted.first.expiresAt.difference(now), _emit);
    emit(
      AlarmListState(
        now: now,
        entries: _dependencies.entries(alarms, now),
        deleted: deleted,
        next: _next,
        canRing: _canRing,
        loaded: true,
      ),
    );
  }

  Future<void> setEnabled(String id, {required bool enabled}) =>
      _dependencies.setEnabled(id, enabled: enabled);

  /// «Deshacer» de una recién eliminada.
  Future<void> restore(DeletedAlarm deleted) =>
      _dependencies.restoreAlarm(deleted);

  /// Pide a Android el permiso de alarmas exactas y vuelve a leerlo.
  Future<void> requestPermission() async {
    await _dependencies.scheduler.requestPermissions();
    await _dependencies.nextAlarm.refresh();
  }

  @override
  Future<void> close() async {
    _timer.cancel();
    _undoTimer?.cancel();
    for (final StreamSubscription<Object?> subscription in _subscriptions) {
      unawaited(subscription.cancel());
    }
    return super.close();
  }
}
