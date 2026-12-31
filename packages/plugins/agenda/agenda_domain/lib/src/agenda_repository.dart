import 'agenda_entry.dart';

/// Guarda la agenda. Los elementos salen ordenados por el id.
abstract interface class AgendaRepository {
  /// Todo lo guardado. Emite al suscribirse y en cada cambio.
  Stream<List<AgendaEntry>> watchEntries();

  Future<List<AgendaEntry>> getEntries();

  /// El de id [id] (el de su `AgendaItem`); `null` si no está.
  Future<AgendaEntry?> getEntry(String id);

  /// Crea o sustituye por id, todo a la vez: separar un día de su serie son
  /// dos cambios que no pueden quedar a medias.
  Future<void> saveEntries(List<AgendaEntry> entries);

  /// Borra el de id [id]. Sin él no hace nada.
  Future<void> deleteEntry(String id);
}
