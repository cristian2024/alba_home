# plugin_settings

Plugin de los ajustes de Alba: el índice de 08.1, al que se llega manteniendo la hora.

## Qué hace

- **Ajustes** (`/settings`): cerrar, el título y una fila por sección en dos columnas, en el orden de Penpot (de arriba abajo por la izquierda y después por la derecha). Cada fila abre encima la pantalla de su sección.
- Las secciones (`SettingsSection`) son las seis de Penpot: Huawei, alarmas, horario de noche, batería, fotos e idioma. La app elige cuáles enlaza con `SettingsLink` y la ruta de cada una, porque esas pantallas son de otros plugins y este no los conoce.

Por ahora la app enlaza alarmas y fotos. El resto de secciones y el resumen bajo cada título («2 activas · próxima a las 6:30») llegan en la fase 5; el resumen necesita que cada plugin lo publique.

## Uso

```dart
final SettingsPlugin settings = SettingsPlugin(
  links: const <SettingsLink>[
    SettingsLink(section: SettingsSection.alarms, route: AlarmRoutes.base),
    SettingsLink(section: SettingsSection.photos, route: PhotoFrameRoutes.base),
  ],
);
```

`exitRoute` es adónde se sale al cerrar si no hay pantalla a la que volver (por defecto, `/`).

## Ejemplo

`example/` enlaza las seis secciones con pantallas de muestra.

## Tests

`flutter test`, al 100 % de cobertura. No hay dominio: el plugin no tiene reglas, solo ordena las filas que le dan.
