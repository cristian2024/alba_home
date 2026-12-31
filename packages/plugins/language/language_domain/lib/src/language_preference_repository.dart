/// Dónde se guarda el idioma que eligió el usuario en Ajustes (08.4). Toda
/// implementación pasa `languagePreferenceRepositoryContract` de
/// `package:language_domain/testing.dart`.
abstract interface class LanguagePreferenceRepository {
  /// El código del idioma elegido («es», «en»), o `null` si aún no eligió
  /// ninguno (se usa el del sistema).
  Future<String?> get();

  Future<void> save(String languageCode);
}
