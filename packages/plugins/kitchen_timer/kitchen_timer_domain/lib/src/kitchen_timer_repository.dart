import 'kitchen_timer.dart';
import 'saved_time.dart';

/// Guarda los temporizadores y los tiempos guardados.
abstract interface class KitchenTimerRepository {
  /// Los temporizadores, del más antiguo al más nuevo. Emite al suscribirse y
  /// en cada cambio.
  Stream<List<KitchenTimer>> watchTimers();

  /// Los temporizadores, del más antiguo al más nuevo.
  Future<List<KitchenTimer>> getTimers();

  Future<KitchenTimer?> getTimer(String id);

  /// Crea o sustituye por id.
  Future<void> saveTimer(KitchenTimer timer);

  /// Borra el temporizador [id]. Sin él no hace nada.
  Future<void> deleteTimer(String id);

  /// Los tiempos guardados, del usado más recientemente al más antiguo.
  /// Emite al suscribirse y en cada cambio.
  Stream<List<SavedTime>> watchSavedTimes();

  /// Los tiempos guardados, del usado más recientemente al más antiguo.
  Future<List<SavedTime>> getSavedTimes();

  /// Crea o sustituye por id.
  Future<void> saveSavedTime(SavedTime time);

  /// Borra el tiempo guardado [id]. Sin él no hace nada.
  Future<void> deleteSavedTime(String id);

  /// Si ya se pusieron los tiempos guardados de fábrica. Sirve para no
  /// volver a ponerlos cuando el usuario los ha borrado todos.
  Future<bool> savedTimesSeeded();

  /// Anota que ya se pusieron los tiempos guardados de fábrica.
  Future<void> markSavedTimesSeeded();
}
