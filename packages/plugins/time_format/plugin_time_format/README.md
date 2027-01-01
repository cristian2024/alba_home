# plugin_time_format

Plugin del formato de hora de Alba: la pantalla de 11.1, a la que se llega desde Ajustes.

## Qué hace

- **Al iniciarse** pone el formato guardado (24 horas si aún no hay ninguno) en `TimeFormatCoordinator` (`time_format`), con «a. m.» y «p. m.» en el idioma actual. Los demás plugins escriben sus horas con él.
- **Formato de hora** (`/time-format`): una ficha por formato, con la misma hora escrita a su manera. Elegir una lo cambia al momento y lo guarda.
- **Al cambiar de idioma** pasa de «a. m.» a «AM», sin cambiar el formato.
- **Ajustes**: registra una `SettingsSummaryQuery` (`settings_contract`) con el nombre de `TimeFormatRoutes.base`: «24 horas» o «12 horas».

## Composición

La app registra `TimeFormatRepository` con `TimeFormatSharedPreferences` y crea `TimeFormatPlugin(locator: …)` antes que los plugins que escriben horas. Sin este plugin, todo sale con 24 horas.

## Ejemplo

`example/` muestra la fila como en Ajustes y abre la pantalla.

## Tests

`flutter test`. El plugin pasa los tests de contrato de `SettingsSummaryQuery`.
