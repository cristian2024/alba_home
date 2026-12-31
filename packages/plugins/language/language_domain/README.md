# language_domain

Dominio del idioma de Alba, en Dart puro.

- `PreferredLanguage.resolve`: el idioma con el que arranca Alba. Es el que eligió el usuario si Alba lo tiene; si no (aún no eligió, o el guardado ya no existe), el del sistema.
- `LanguagePreferenceRepository`: dónde se guarda el idioma elegido en Ajustes (08.4). El adaptador lo elige la app (`language_shared_preferences`).

`package:language_domain/testing.dart`: `languagePreferenceRepositoryContract`, que toda implementación debe pasar, e `InMemoryLanguagePreferenceRepository`.

## Tests

`dart test`, al 100 % de cobertura.
