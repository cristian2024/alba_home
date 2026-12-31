import 'package:test/test.dart';

import '../language_preference_repository.dart';

/// Tests de contrato de [LanguagePreferenceRepository]. Toda implementación
/// debe pasarlos.
///
/// - [create] devuelve un repositorio vacío.
/// - [dispose], si se da, lo libera al terminar.
void languagePreferenceRepositoryContract(
  String implementation, {
  required Future<LanguagePreferenceRepository> Function() create,
  Future<void> Function(LanguagePreferenceRepository repository)? dispose,
}) {
  group('LanguagePreferenceRepository ($implementation)', () {
    late LanguagePreferenceRepository repository;

    setUp(() async => repository = await create());
    tearDown(() async => dispose?.call(repository));

    test('vacío no tiene idioma elegido', () async {
      expect(await repository.get(), isNull);
    });

    test('guarda y sustituye el idioma', () async {
      await repository.save('en');
      expect(await repository.get(), 'en');

      await repository.save('es');
      expect(await repository.get(), 'es');
    });
  });
}
