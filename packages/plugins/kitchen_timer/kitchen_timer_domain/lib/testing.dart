/// Dobles de prueba y tests de contrato de `kitchen_timer_domain`.
library;

import 'dart:async';

import 'kitchen_timer_domain.dart';

export 'src/testing/kitchen_timer_repository_contract.dart';

/// [KitchenTimerRepository] en memoria. Cumple
/// `kitchenTimerRepositoryContract`.
class InMemoryKitchenTimerRepository implements KitchenTimerRepository {
  final Map<String, KitchenTimer> _timers = <String, KitchenTimer>{};
  final Map<String, SavedTime> _savedTimes = <String, SavedTime>{};
  bool _seeded = false;
  final StreamController<List<KitchenTimer>> _timerChanges = StreamController<List<KitchenTimer>>.broadcast();
  final StreamController<List<SavedTime>> _savedChanges = StreamController<List<SavedTime>>.broadcast();

  List<KitchenTimer> get _sortedTimers => _timers.values.toList()
    ..sort((KitchenTimer a, KitchenTimer b) {
      final int byCreation = a.createdAt.compareTo(b.createdAt);
      return byCreation != 0 ? byCreation : a.id.compareTo(b.id);
    });

  List<SavedTime> get _sortedSaved => _savedTimes.values.toList()
    ..sort((SavedTime a, SavedTime b) {
      final int byUse = b.lastUsedAt.compareTo(a.lastUsedAt);
      return byUse != 0 ? byUse : a.id.compareTo(b.id);
    });

  @override
  Stream<List<KitchenTimer>> watchTimers() => _replayCurrent(() => _sortedTimers, _timerChanges.stream);

  @override
  Future<List<KitchenTimer>> getTimers() async => _sortedTimers;

  @override
  Future<KitchenTimer?> getTimer(String id) async => _timers[id];

  @override
  Future<void> saveTimer(KitchenTimer timer) async {
    _timers[timer.id] = timer;
    _timerChanges.add(_sortedTimers);
  }

  @override
  Future<void> deleteTimer(String id) async {
    if (_timers.remove(id) != null) {
      _timerChanges.add(_sortedTimers);
    }
  }

  @override
  Stream<List<SavedTime>> watchSavedTimes() => _replayCurrent(() => _sortedSaved, _savedChanges.stream);

  @override
  Future<List<SavedTime>> getSavedTimes() async => _sortedSaved;

  @override
  Future<void> saveSavedTime(SavedTime time) async {
    _savedTimes[time.id] = time;
    _savedChanges.add(_sortedSaved);
  }

  @override
  Future<void> deleteSavedTime(String id) async {
    if (_savedTimes.remove(id) != null) {
      _savedChanges.add(_sortedSaved);
    }
  }

  @override
  Future<bool> savedTimesSeeded() async => _seeded;

  @override
  Future<void> markSavedTimesSeeded() async => _seeded = true;

  /// Cierra los streams.
  Future<void> close() async {
    await _timerChanges.close();
    await _savedChanges.close();
  }
}

/// Emite [current] al suscribirse y después [changes], suscribiéndose a
/// [changes] en el mismo momento para no perder nada.
Stream<T> _replayCurrent<T>(T Function() current, Stream<T> changes) {
  StreamSubscription<T>? subscription;
  late final StreamController<T> controller;
  controller = StreamController<T>(
    onListen: () {
      controller.add(current());
      subscription = changes.listen(controller.add, onDone: controller.close);
    },
    // No devuelve el futuro de cancel(): `first` lo esperaría y, con el
    // reloj simulado de testWidgets, no se completa.
    onCancel: () {
      unawaited(subscription?.cancel());
    },
  );
  return controller.stream;
}
