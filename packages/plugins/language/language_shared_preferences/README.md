# language_shared_preferences

Adaptador del idioma elegido en Ajustes (08.4) sobre shared_preferences.

- `SharedPreferencesLanguagePreferenceRepository`: implementa `LanguagePreferenceRepository` de `language_domain` con la clave `language.code`. Pasa sus tests de contrato.
- `LanguageSharedPreferences`: el `DependencyModule` que la app pone en su lista de adaptadores.

## Uso

```dart
List<DependencyModule> adapters() => const <DependencyModule>[
  LanguageSharedPreferences(),
];
```

## Tests

`flutter test`, con shared_preferences en memoria, al 100 % de cobertura.
