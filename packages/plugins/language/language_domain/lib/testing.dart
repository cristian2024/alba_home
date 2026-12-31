/// Dobles de prueba y tests de contrato de `language_domain`.
library;

import 'language_domain.dart';

export 'src/testing/language_preference_repository_contract.dart';

/// [LanguagePreferenceRepository] en memoria. Cumple
/// `languagePreferenceRepositoryContract`.
class InMemoryLanguagePreferenceRepository implements LanguagePreferenceRepository {
  InMemoryLanguagePreferenceRepository({String? languageCode}) : _languageCode = languageCode;

  String? _languageCode;

  @override
  Future<String?> get() async => _languageCode;

  @override
  Future<void> save(String languageCode) async => _languageCode = languageCode;
}
