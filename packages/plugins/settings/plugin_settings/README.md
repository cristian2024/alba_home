# plugin_settings

Plugin de los ajustes de Alba: el índice de 08.1, al que se llega manteniendo la hora.

## Qué hace

- **Ajustes** (`/settings`): cerrar, el título y una fila por sección en dos columnas, en el orden de Penpot (por filas, de izquierda a derecha). Si no caben, el índice se desliza y la fila siguiente asoma por abajo. Cada fila abre encima la pantalla de su sección.
- Las secciones (`SettingsSection`) son las ocho de Penpot: Huawei, batería, alarmas, agenda, horario de noche, fotos, idioma y formato de hora. La app elige cuáles enlaza con `SettingsLink` y la ruta de cada una, porque esas pantallas son de otros plugins y este no los conoce.

- **Resumen** bajo cada título («2 activas · próxima a las 6:30»): lo publica el plugin dueño de la sección como `SettingsSummaryQuery` (`settings_contract`), registrada en el `ServiceLocator` con el nombre de la ruta de su pantalla. Si el resumen pide atención («Pendiente · recomendado»), la fila va en ocre. Sin `locator`, o si la sección no publica resumen, la fila lleva solo el título.

## Uso

```dart
final SettingsPlugin settings = SettingsPlugin(
  locator: locator,
  links: const <SettingsLink>[
    SettingsLink(section: SettingsSection.alarms, route: AlarmRoutes.base),
    SettingsLink(section: SettingsSection.photos, route: PhotoFrameRoutes.base),
  ],
);
```

`openRoute` cambia cómo se abre una sección (por defecto, `push`): Alba va a su modo con `go` si la sección es uno. `exitRoute` es adónde se sale al cerrar si no hay pantalla a la que volver (por defecto, `/`).

## Ejemplo

`example/` enlaza las ocho secciones con pantallas de muestra.

## Tests

`flutter test`, al 100 % de cobertura. No hay dominio: el plugin no tiene reglas, solo ordena las filas que le dan.
