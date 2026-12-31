# Changelog

## 0.1.1 - 2026-12-08

### Añadido

- Resumen para Ajustes: `PhotoFramePlugin` es una `SettingsSummaryQuery` (`settings_contract`) y se registra con el nombre de `PhotoFrameRoutes.base`. Dice cuántas fotos hay y cada cuánto cambian, o si la carpeta está vacía, si no se muestran o si falta el permiso. Pasa sus tests de contrato.

## 0.1.0 - 2026-12-07

### Añadido

- Pantallas de Fotos: sin permiso (06.3), carpeta vacía con los pasos por USB (06.1) y ajustes de la presentación (06.2), con fichas para elegir el intervalo y el orden, y «Abrir carpeta» si la app registra `PhotoFolder`.
- `PhotoFrameService`: reparte las fotos según los ajustes, guarda por dónde va y publica la foto actual como `CurrentPhotoQuery`.
- `PhotoFramePlugin`, con textos en español e inglés y app de ejemplo.
