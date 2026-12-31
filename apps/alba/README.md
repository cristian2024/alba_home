# alba

App de Alba: el punto de composición que ensambla los plugins (reloj, alarma, batería, sonidos, cocina y fotos) y elige sus adaptadores. Corre en horizontal sobre el Mate 20 Lite como pantalla de inicio.

## Estado

Compone el reloj, la alarma, la batería, los sonidos, la cocina, las fotos, el idioma, la guía de Huawei y los ajustes:

- **Adaptadores** (`lib/src/alba_composition.dart`): `IsarStorage` con `ClockIsar`, `AlarmIsar`, `BatteryGuardIsar` y `KitchenTimerIsar`, `AlarmSchedulerModule` (paquete `alarm`), `AudioPlaybackModule` (`just_audio`), `BatteryReaderModule` (lector de batería de Android), `DisplayControlAndroidModule` (pantalla encendida, brillo y modo inmersivo), `AmbientSoundsSharedPreferences` (preferencias de los sonidos), `PhotoSourceLocalFolderModule` (la carpeta `Alba/Fotos`, que también abre en el gestor de archivos), `PhotoFrameSharedPreferences` (ajustes de las fotos), `LanguageSharedPreferences` (el idioma elegido), `HuaweiGuideSharedPreferences` (si la guía de Huawei está hecha) y `HuaweiGuideAndroidModule` (abre *Inicio de aplicaciones* de EMUI). Es el único sitio que nombra tecnologías.
- **Plugins**: `ApplianceModePlugin` (primero, para ocultar las barras cuanto antes), `LanguagePlugin` (pone el idioma elegido antes de que el resto pinte nada), `PhotoFramePlugin` (antes que el reloj, que toma la foto actual al iniciarse), `ClockPlugin`, `AlarmPlugin`, `BatteryGuardPlugin` (después de la alarma, que registra la próxima alarma), `AmbientSoundsPlugin`, `KitchenTimerPlugin`, `HuaweiGuidePlugin` y `SettingsPlugin`, con su ciclo de vida (`PluginLifecycleManager`). Un plugin que falla al iniciar no impide arrancar a los demás. El reloj es el inicio (el de `albaModes`), aunque no sea el primero de la lista.
- **Avisos y bloques**: `AmbientHost` junta los bloques de estado y los avisos de los plugins, aplica las horas de silencio de noche y es el `AmbientFeed` del reloj. `AmbientAlertNavigator` abre la pantalla del aviso a pantalla completa que gana (la alarma sonando, la batería crítica o un temporizador terminado), esté donde esté la app. Mientras siga activo no se puede quitar de delante: si algo lo tapa (el botón de inicio, el gesto atrás), vuelve a abrirlo al momento.
- **Modos**: se recorren deslizando (09.1), con la página siguiendo al dedo: cada modo es una rama de un `StatefulShellRoute` y `ModePager` las pone en un `PageView`. Sonidos queda a la izquierda del reloj y Cocina a la derecha. Los puntos de modo se ven siempre abajo, tenues, y del todo mientras se desliza (Penpot solo los muestra al deslizar; así se ve que hay más pantallas). El gesto atrás vuelve al reloj y tocar el bloque de un sonido o de un temporizador cambia a su modo (`openAlbaRoute`). El resto de pantallas (alarmas, avisos) se abren encima.
- **Modo aparato**: sin barras del sistema y, mientras está enchufado, con la pantalla siempre encendida (`ApplianceModePlugin`).
- **Vuelta al reloj**: tras un minuto sin tocar la pantalla, fuera del reloj, se vuelve a él (`IdleReturn`). No quita un aviso a pantalla completa (la alarma sonando, la batería crítica, un temporizador terminado): espera a que se cierre.
- **Pantalla de inicio**: la actividad declara `HOME` y `DEFAULT`. Elegida como inicio, arranca sola al encender y el botón de inicio vuelve al reloj: `MainActivity` pide la ruta `/` por el canal de navegación del motor y el router quita lo que hubiera encima, salvo un aviso a pantalla completa, que vuelve a salir.
- **Noche**: con la fase del reloj (`NightModeQuery`), toda la app pasa a negro y ámbar.
- **Pantalla**: `AppViewport` ajusta todo al espacio útil (el diseño es de 891 × 411 dp; el Mate 20 Lite da unos 750 × 330 con su densidad de fábrica).
- **Idioma**: el elegido en Ajustes o, si no, el del sistema (español o inglés); las páginas abiertas cambian de idioma con `LanguageRebuilder`.

Mantener la hora abre Ajustes (08.1) con sus seis secciones (`albaSettingsLinks`): la guía de Huawei, Alarmas, Horario de noche, Avisos de batería, Fotos e Idioma. Cada fila lleva el resumen que publica su plugin con el nombre de su ruta («1 activa · próxima a las 6:30»); la de Huawei va en ocre mientras está pendiente.

## Uso

```bash
melos bs
cd apps/alba && flutter run
```

APK de release: `melos run build:apk` desde la raíz.

## Android

- `minSdk` 24 (el teléfono tiene Android 10) y `compileSdk` 37, que exige `permission_handler`.
- Los permisos de `alarm` (alarmas exactas, primer plano, pantalla completa, arranque al encender, notificaciones) llegan con su manifiesto.
- Orientación horizontal (`sensorLandscape`).
- Pantalla de inicio: filtro `HOME` + `DEFAULT` y `launchMode="singleTask"`, para que el botón de inicio llegue a la misma actividad.
- Almacenamiento (`READ_EXTERNAL_STORAGE` y `WRITE_EXTERNAL_STORAGE`) y `requestLegacyExternalStorage` para leer y crear `Alba/Fotos`, la carpeta a la que llegan las fotos por USB.
- Identificador `com.uranodev.alba`. No se cambia: Android lo trataría como otra app y se perderían las alarmas, los ajustes y la elección como pantalla de inicio.
- Firma de release desde `android/key.properties` (`storeFile`, `storePassword`, `keyAlias`, `keyPassword`), que no se versiona, igual que la llave. Sin ese archivo, la release se firma con la llave de depuración.

## Tests

`flutter test` en esta carpeta, o `melos run test` desde la raíz. Los tests arrancan la app real con los adaptadores en memoria.
