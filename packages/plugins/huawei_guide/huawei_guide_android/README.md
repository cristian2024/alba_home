# huawei_guide_android

Adaptador de `AppLaunchSettings` (de `huawei_guide_domain`) para Android, con un plugin nativo propio (`HuaweiGuideAndroidPlugin`, canal `alba/huawei_guide`).

`AndroidAppLaunchSettings.open()` prueba, en orden:

1. *Inicio de aplicaciones* de EMUI 9 y 10 (`com.huawei.systemmanager/.startupmgr.ui.StartupNormalAppListActivity`).
2. La de EMUI 8 (`.appcontrol.activity.StartupAppControlActivity`).
3. *Batería* (`Intent.ACTION_POWER_USAGE_SUMMARY`), donde está *Inicio de aplicaciones*.
4. El Administrador del teléfono (`com.huawei.systemmanager`), desde el que se llega a mano.

En EMUI 10 las dos primeras piden `com.huawei.permission.external_app_settings.USE_COMPONENT`, que es `signature|privileged`: solo la tienen las apps del sistema, así que en el Mate 20 Lite se abre *Batería* y se toca *Inicio de aplicaciones*.

Devuelve `false` si no está el Administrador del teléfono (no es un Huawei), si no se abre ninguna o fuera de Android. `HuaweiGuideAndroidModule` es el `DependencyModule` que la app pone en su lista de adaptadores.

## Tests

`flutter test` con el canal simulado, al 100 % de cobertura. Que cada pantalla se abra solo se comprueba en el teléfono.
