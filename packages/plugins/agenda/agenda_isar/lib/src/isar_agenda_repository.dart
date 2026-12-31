import 'package:agenda_domain/agenda_domain.dart';
import 'package:storage_isar/adapter.dart';

import 'agenda_mapper.dart';
import 'models/isar_agenda_entry.dart';

/// [AgendaRepository] sobre Isar. Pasa `agendaRepositoryContract`. Toda
/// escritura va en una transacción.
class IsarAgendaRepository implements AgendaRepository {
  IsarAgendaRepository(this._isar);

  final Isar _isar;

  IsarCollection<IsarAgendaEntry> get _entries => _isar.isarAgendaEntrys;

  QueryBuilder<IsarAgendaEntry, IsarAgendaEntry, QAfterSortBy> get _query =>
      _entries.where().sortById();

  @override
  Stream<List<AgendaEntry>> watchEntries() =>
      _query.watch(fireImmediately: true).map(_toDomain);

  @override
  Future<List<AgendaEntry>> getEntries() async =>
      _toDomain(await _query.findAll());

  @override
  Future<AgendaEntry?> getEntry(String id) async {
    final IsarAgendaEntry? model = await _entries.getById(id);
    return model == null ? null : AgendaMapper.fromIsar(model);
  }

  @override
  Future<void> saveEntries(List<AgendaEntry> entries) => _isar.writeTxn(
    () => _entries.putAllById(entries.map(AgendaMapper.toIsar).toList()),
  );

  @override
  Future<void> deleteEntry(String id) =>
      _isar.writeTxn(() => _entries.deleteById(id));

  static List<AgendaEntry> _toDomain(List<IsarAgendaEntry> models) =>
      models.map(AgendaMapper.fromIsar).toList();
}
