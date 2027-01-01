import 'package:test/test.dart';
import 'package:time_format/time_format.dart';

import '../time_format_repository.dart';

/// Tests de contrato de [TimeFormatRepository]. Toda implementación
/// debe pasarlos.
///
/// - [create] devuelve un repositorio vacío.
/// - [dispose], si se da, lo libera al terminar.
void timeFormatRepositoryContract(
  String implementation, {
  required Future<TimeFormatRepository> Function() create,
  Future<void> Function(TimeFormatRepository repository)? dispose,
}) {
  group('TimeFormatRepository ($implementation)', () {
    late TimeFormatRepository repository;

    setUp(() async => repository = await create());
    tearDown(() async => dispose?.call(repository));

    test('vacío no tiene formato elegido', () async {
      expect(await repository.get(), isNull);
    });

    test('guarda y sustituye el formato', () async {
      await repository.save(TimeFormat.hours12);
      expect(await repository.get(), TimeFormat.hours12);

      await repository.save(TimeFormat.hours24);
      expect(await repository.get(), TimeFormat.hours24);
    });
  });
}
