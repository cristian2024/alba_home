# plugin_huawei_guide

Plugin de la guía de Huawei de Alba: la pantalla de 08.5, a la que se llega desde Ajustes. EMUI cierra las apps que considera inactivas; sin desactivarlo, podría detener Alba de noche y la alarma no sonaría.

## Qué hace

- **Guía** (`/huawei-guide`): el porqué, «Abrir ajustes» (abre *Batería › Inicio de aplicaciones* con `AppLaunchSettings`; si el teléfono no la tiene, lo dice), el estado y los cuatro pasos.
- **Estado**: Android no deja a una app leer ese ajuste de EMUI, así que la guía no puede comprobarlo sola, como decía Penpot. El usuario la marca con «Ya lo hice» (y la puede deshacer); se guarda en `HuaweiGuideRepository`. El paso 4 dice «Vuelve aquí y pulsa «Ya lo hice»».
- **Ajustes**: registra una `SettingsSummaryQuery` (`settings_contract`) con el nombre de `HuaweiGuideRoutes.base`. Mientras está pendiente da «Pendiente · recomendado» y pide atención, así que la fila del índice va en ocre; hecha, da «Hecho».

## Composición

La app registra `HuaweiGuideRepository` con `HuaweiGuideSharedPreferences` (`huawei_guide_shared_preferences`) y `AppLaunchSettings` con `HuaweiGuideAndroidModule` (`huawei_guide_android`), crea `HuaweiGuidePlugin(locator: …)`, llama a `initialize()` y añade `plugin.routes` a su `GoRouter`. `exitRoute` es adónde se sale si no hay pantalla a la que volver (por defecto, `/`).

## Ejemplo

`example/` muestra la fila de la guía como en Ajustes, con los adaptadores reales: en un Huawei, «Abrir ajustes» abre la pantalla de EMUI.

## Tests

`flutter test`, al 100 % de cobertura. El plugin pasa los tests de contrato de `SettingsSummaryQuery`.
