import 'package:language_domain/language_domain.dart';
import 'package:language_domain/testing.dart';
import 'package:test/test.dart';

void main() {
  languagePreferenceRepositoryContract(
    'InMemoryLanguagePreferenceRepository',
    create: () async => InMemoryLanguagePreferenceRepository(),
  );

  test('InMemoryLanguagePreferenceRepository empieza con lo que se le pasa', () async {
    expect(await InMemoryLanguagePreferenceRepository(languageCode: 'en').get(), 'en');
  });

  group('PreferredLanguage', () {
    const List<String> supported = <String>['es', 'en'];

    test('usa el elegido si Alba lo tiene', () {
      expect(PreferredLanguage.resolve(saved: 'en', system: 'es', supported: supported), 'en');
    });

    test('sin elegir, usa el del sistema', () {
      expect(PreferredLanguage.resolve(saved: null, system: 'es', supported: supported), 'es');
    });

    test('un idioma guardado que ya no existe usa el del sistema', () {
      expect(PreferredLanguage.resolve(saved: 'ca', system: 'en', supported: supported), 'en');
    });
  });
}
