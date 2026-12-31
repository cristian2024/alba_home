import 'package:test/test.dart';

import '../huawei_guide_repository.dart';

/// Tests de contrato de [HuaweiGuideRepository]. Toda implementación debe
/// pasarlos.
///
/// - [create] devuelve un repositorio vacío.
/// - [dispose], si se da, lo libera al terminar.
void huaweiGuideRepositoryContract(
  String implementation, {
  required Future<HuaweiGuideRepository> Function() create,
  Future<void> Function(HuaweiGuideRepository repository)? dispose,
}) {
  group('HuaweiGuideRepository ($implementation)', () {
    late HuaweiGuideRepository repository;

    setUp(() async => repository = await create());
    tearDown(() async => dispose?.call(repository));

    test('vacío está sin completar', () async {
      expect(await repository.isDone(), isFalse);
    });

    test('guarda que está hecha y que vuelve a estar pendiente', () async {
      await repository.setDone(true);
      expect(await repository.isDone(), isTrue);

      await repository.setDone(false);
      expect(await repository.isDone(), isFalse);
    });
  });
}
