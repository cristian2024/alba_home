import 'package:kitchen_timer_domain/kitchen_timer_domain.dart';
import 'package:storage_isar/adapter.dart';

import 'kitchen_timer_mapper.dart';
import 'models/isar_kitchen_settings.dart';
import 'models/isar_kitchen_timer.dart';
import 'models/isar_saved_time.dart';

/// [KitchenTimerRepository] sobre Isar. Pasa `kitchenTimerRepositoryContract`.
/// Toda escritura va en una transacción.
class IsarKitchenTimerRepository implements KitchenTimerRepository {
  IsarKitchenTimerRepository(this._isar);

  final Isar _isar;

  IsarCollection<IsarKitchenTimer> get _timers => _isar.isarKitchenTimers;
  IsarCollection<IsarSavedTime> get _savedTimes => _isar.isarSavedTimes;
  IsarCollection<IsarKitchenSettings> get _settings => _isar.isarKitchenSettings;

  QueryBuilder<IsarKitchenTimer, IsarKitchenTimer, QAfterSortBy> get _timersQuery =>
      _timers.where().sortByCreatedAt().thenById();

  QueryBuilder<IsarSavedTime, IsarSavedTime, QAfterSortBy> get _savedQuery =>
      _savedTimes.where().sortByLastUsedAtDesc().thenById();

  @override
  Stream<List<KitchenTimer>> watchTimers() => _timersQuery.watch(fireImmediately: true).map(_timersToDomain);

  @override
  Future<List<KitchenTimer>> getTimers() async => _timersToDomain(await _timersQuery.findAll());

  @override
  Future<KitchenTimer?> getTimer(String id) async {
    final IsarKitchenTimer? model = await _timers.getById(id);
    return model == null ? null : KitchenTimerMapper.fromIsar(model);
  }

  @override
  Future<void> saveTimer(KitchenTimer timer) =>
      _isar.writeTxn(() => _timers.putById(KitchenTimerMapper.toIsar(timer)));

  @override
  Future<void> deleteTimer(String id) => _isar.writeTxn(() => _timers.deleteById(id));

  @override
  Stream<List<SavedTime>> watchSavedTimes() => _savedQuery.watch(fireImmediately: true).map(_savedToDomain);

  @override
  Future<List<SavedTime>> getSavedTimes() async => _savedToDomain(await _savedQuery.findAll());

  @override
  Future<void> saveSavedTime(SavedTime time) =>
      _isar.writeTxn(() => _savedTimes.putById(KitchenTimerMapper.savedToIsar(time)));

  @override
  Future<void> deleteSavedTime(String id) => _isar.writeTxn(() => _savedTimes.deleteById(id));

  @override
  Future<bool> savedTimesSeeded() async =>
      (await _settings.get(IsarKitchenSettings.singletonId))?.savedTimesSeeded ?? false;

  @override
  Future<void> markSavedTimesSeeded() =>
      _isar.writeTxn(() => _settings.put(IsarKitchenSettings()..savedTimesSeeded = true));

  static List<KitchenTimer> _timersToDomain(List<IsarKitchenTimer> models) =>
      models.map(KitchenTimerMapper.fromIsar).toList();

  static List<SavedTime> _savedToDomain(List<IsarSavedTime> models) =>
      models.map(KitchenTimerMapper.savedFromIsar).toList();
}
