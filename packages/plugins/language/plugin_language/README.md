# plugin_language

Plugin del idioma de Alba: la pantalla de 08.4, a la que se llega desde Ajustes.

## Qué hace

- **Al iniciarse** pone el idioma que eligió el usuario, si Alba lo tiene; si no (aún no eligió, o el guardado ya no existe), deja el del sistema (`PreferredLanguage` de `language_domain`).
- **Idioma** (`/language`): una ficha por idioma, con el actual marcado, y la nota de que cambia al momento. Elegir uno lo cambia en toda la app con `LocalizationCoordinator.setLanguage` (también los días y los meses del reloj) y lo guarda.
- Solo salen los idiomas que Alba tiene traducidos (`LocalizationCoordinator.supportedLanguageCodes`: español e inglés). Penpot muestra seis; los demás aparecerán solos cuando lleguen sus traducciones.
- Cada idioma se nombra en su propio idioma («Español», «English»), lo lea quien lo lea.
- **Ajustes**: registra una `SettingsSummaryQuery` (`settings_contract`) con el nombre de `LanguageRoutes.base`, el resumen de su fila en el índice: el nombre del idioma actual. Emite de nuevo al cambiarlo.

## Composición

La app registra `LanguagePreferenceRepository` (de `language_domain`) con `LanguageSharedPreferences` de `language_shared_preferences`, crea `LanguagePlugin(locator: …)`, llama a `initialize()` y añade `plugin.routes` a su `GoRouter`. `exitRoute` es adónde se sale si no hay pantalla a la que volver (por defecto, `/`).

## Ejemplo

`example/` muestra la fila del idioma como en Ajustes y abre la pantalla. El idioma se guarda en shared_preferences y vuelve al reabrir la app.

## Tests

`flutter test`, al 100 % de cobertura. El plugin pasa los tests de contrato de `SettingsSummaryQuery`.
