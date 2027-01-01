# Changelog

## 0.2.2 - 2027-01-01

### Añadido

- Sección «Formato de hora» (`SettingsSection.timeFormat`).

## 0.2.1 - 2026-12-31

### Añadido

- Sección `agenda`.
- `openRoute`: la app decide cómo se abre cada sección.

### Cambiado

- El índice va por filas, como en 08.1, y con siete secciones se desliza: la última fila asoma por abajo.

## 0.2.0 - 2026-12-08

### Añadido

- Resumen bajo el título de cada fila: la `SettingsSummaryQuery` (`settings_contract`) que el plugin de la sección registra con el nombre de su ruta. Con atención, la fila va en ocre.
- `locator` opcional en `SettingsPlugin`, de donde salen los resúmenes.

## 0.1.0 - 2026-12-07

### Añadido

- Índice de ajustes (08.1) con `SettingsSection` y `SettingsLink`: las secciones en dos columnas en el orden de Penpot, cada una enlazada por la app a la pantalla de su plugin.
- `SettingsPlugin`, con textos en español e inglés y app de ejemplo.
