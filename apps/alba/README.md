# alba

App de Alba: el punto de composición que ensambla los plugins (reloj, alarma, batería, sonidos, cocina, agenda y fotos) y elige sus adaptadores. Corre en horizontal sobre el Mate 20 Lite como pantalla de inicio.

## Estado

Compone el reloj, la alarma, la batería, los sonidos, la cocina, la agenda, las fotos, el idioma, el formato de hora, la guía de Huawei y los ajustes:

- **Adaptadores** (`lib/src/alba_composition.dart`): `IsarStorage` con `ClockIsar`, `AlarmIsar`, `BatteryGuardIsar`, `KitchenTimerIsar` y `AgendaIsar`, `AlarmSchedulerModule` (paquete `alarm`), `AudioPlaybackModule` (`just_audio`), `BatteryReaderModule` (lector de batería de Android), `DisplayControlAndroidModule` (pantalla encendida, brillo y modo inmersivo), `AmbientSoundsSharedPreferences` (preferencias de los sonidos), `PhotoSourceLocalFolderModule` (la carpeta `Alba/Fotos`, que también abre en el gestor de archivos), `PhotoFrameSharedPreferences` (ajustes de las fotos), `LanguageSharedPreferences` (el idioma elegido), `TimeFormatSharedPreferences` (el formato de hora), `HuaweiGuideSharedPreferences` (si la guía de Huawei está hecha) y `HuaweiGuideAndroidModule` (abre *Inicio de aplicaciones* de EMUI). Es el único sitio que nombra tecnologías.
- **Plugins**: `ApplianceModePlugin` (primero, para ocultar las barras cuanto antes), `LanguagePlugin` (pone el idioma elegido antes de que el resto pinte nada), `TimeFormatPlugin` (pone el formato de hora, después del idioma y antes de quien escribe horas), `PhotoFramePlugin` (antes que el reloj, que toma la foto actual al iniciarse), `ClockPlugin`, `AlarmPlugin`, `BatteryGuardPlugin` (después de la alarma, que registra la próxima alarma), `AmbientSoundsPlugin`, `KitchenTimerPlugin`, `AgendaPlugin` (después del reloj, que registra el horario de noche), `HuaweiGuidePlugin` y `SettingsPlugin`, con su ciclo de vida (`PluginLifecycleManager`). Un plugin que falla al iniciar no impide arrancar a los demás. El reloj es el inicio (el de `albaModes`), aunque no sea el primero de la lista.
- **Avisos y bloques**: `AmbientHost` junta los bloques de estado y los avisos de los plugins, aplica las horas de silencio de noche y es el `AmbientFeed` del reloj. `AmbientAlertNavigator` abre la pantalla del aviso a pantalla completa que gana (la alarma sonando, un temporizador terminado, la batería crítica o un aviso de la agenda), esté donde esté la app. Los de la agenda esperan callados a que acaben los otros (`watchFullScreenAbove`). Mientras siga activo no se puede quitar de delante: si algo lo tapa (el botón de inicio, el gesto atrás), vuelve a abrirlo al momento.
- **Modos**: se recorren deslizando (09.1), con la página siguiendo al dedo: cada modo es una rama de un `StatefulShellRoute` y `ModePager` las pone en un `PageView`. Sonidos queda a la izquierda del reloj y, a la derecha, Cocina y Agenda. Los puntos de modo se ven siempre abajo, tenues, y del todo mientras se desliza (Penpot solo los muestra al deslizar; así se ve que hay más pantallas). El gesto atrás vuelve al reloj y tocar el bloque de un sonido, de un temporizador o de la agenda cambia a su modo (`openAlbaRoute`). El resto de pantallas (alarmas, avisos) se abren encima.
- **Modo aparato**: sin barras del sistema y, mientras está enchufado, con la pantalla siempre encendida (`ApplianceModePlugin`).
- **Vuelta al reloj**: tras un minuto sin tocar la pantalla, fuera del reloj, se vuelve a él (`IdleReturn`). No quita un aviso a pantalla completa (la alarma sonando, la batería crítica, un temporizador terminado): espera a que se cierre.
- **Pantalla de inicio**: la actividad declara `HOME` y `DEFAULT`. Elegida como inicio, arranca sola al encender y el botón de inicio vuelve al reloj: `MainActivity` pide la ruta `/` por el canal de navegación del motor y el router quita lo que hubiera encima, salvo un aviso a pantalla completa, que vuelve a salir.
- **Noche**: con la fase del reloj (`NightModeQuery`), toda la app pasa a negro y ámbar.
- **Pantalla**: `AppViewport` ajusta todo al espacio útil (el diseño es de 891 × 411 dp; el Mate 20 Lite da unos 750 × 330 con su densidad de fábrica).
- **Idioma**: el elegido en Ajustes o, si no, el del sistema (español o inglés); las páginas abiertas cambian de idioma con `LanguageRebuilder`.
- **Formato de hora**: 24 horas o, si se elige en Ajustes, 12 con «a. m.» y «p. m.»; las páginas abiertas cambian con `TimeFormatRebuilder`.
- **Textos**: los define la app (ver [Textos](#textos)).

Mantener la hora abre Ajustes (08.1) con sus ocho secciones (`albaSettingsLinks`): la guía de Huawei, Avisos de batería, Alarmas, Agenda, Horario de noche, Fotos, Idioma y Formato de hora. La agenda es un modo: abrirla cierra Ajustes. Cada fila lleva el resumen que publica su plugin con el nombre de su ruta («1 activa · próxima a las 6:30»); la de Huawei va en ocre mientras está pendiente.

## Textos

Todos los textos que se ven son de la app: `assets/i18n/<paquete>/es.json` y `en.json`, uno por paquete, incluidos los comunes de `core_ui`. `bootstrapAlba` los inyecta antes de iniciar los plugins (`injectTranslations`, con la lista de `lib/src/i18n/injected_translations.dart`).

- **Para cambiar un texto** se edita solo aquí. El JSON del paquete es su contrato (qué claves hay y qué datos lleva cada una) y el respaldo si faltara el de la app.
- **Clave o paquete nuevos**: se añaden también aquí, en los dos idiomas; un paquete nuevo, además, a `injectedTranslationPackages` y a `assets:` del `pubspec.yaml`. `test/injected_translations_test.dart` falla si falta o sobra una clave o no coinciden sus parámetros.
- Los que muestra Android fuera de la app (el nombre del aviso silencioso) están en `android/app/src/main/res/values*/strings.xml`, que sustituyen a los del paquete con el mismo nombre.

## Uso

```bash
melos bs
cd apps/alba && flutter run
```

APK de release: `melos run build:apk` desde la raíz (`app-produccion-release.apk`).

### Ambientes

| | `produccion` | `pruebas` |
|---|---|---|
| Identificador | `com.uranodev.alba` | `com.uranodev.alba.pruebas` |
| Nombre | Alba | Alba (pruebas) |
| Pantalla de inicio | Sí | No |

Para Android son dos apps, cada una con sus alarmas y ajustes. Sin `--flavor` se usa `pruebas` (`default-flavor`), también con `flutter run`; para probar Alba como pantalla de inicio, `--flavor produccion`.

## Android

- `minSdk` 24 (el teléfono tiene Android 10) y `compileSdk` 37, que exige `permission_handler`.
- Los permisos de `alarm` (alarmas exactas, primer plano, pantalla completa, arranque al encender, notificaciones) llegan con su manifiesto.
- Orientación horizontal (`sensorLandscape`).
- Pantalla de inicio: filtro `HOME` + `DEFAULT` y `launchMode="singleTask"`, para que el botón de inicio llegue a la misma actividad.
- Almacenamiento (`READ_EXTERNAL_STORAGE` y `WRITE_EXTERNAL_STORAGE`) y `requestLegacyExternalStorage` para leer y crear `Alba/Fotos`, la carpeta a la que llegan las fotos por USB.
- Identificador de producción `com.uranodev.alba`. No se cambia: Android lo trataría como otra app y se perderían las alarmas, los ajustes y la elección como pantalla de inicio.
- Icono adaptable en `mipmap-anydpi-v26`, dibujado en `drawable/ic_launcher_foreground.xml`; el maestro está en `design/logo/alba-icono-app.svg` y el resto del logo, fuera de git, en `marca/`.
- Firma de release desde `android/key.properties` (`storeFile`, `storePassword`, `keyAlias`, `keyPassword`), que no se versiona, igual que la llave. Sin ese archivo, la release se firma con la llave de depuración.

## Tests

`flutter test` en esta carpeta, o `melos run test` desde la raíz. Los tests arrancan la app real con los adaptadores en memoria.

### En el teléfono

`integration_test/` usa los adaptadores de verdad y espera en tiempo real (unos 3 minutos; suenan una alarma, un temporizador y un recordatorio). No corre en la CI, que no tiene teléfono.

```bash
flutter test integration_test -d <id de adb>
```

Van en el ambiente de pruebas, que Flutter desinstala al acabar. La primera vez en una copia recién clonada no la encuentra y la deja instalada; se puede quitar a mano. No pasarles `--flavor produccion`: desinstalaría la Alba de verdad, con sus alarmas.

Lo que ocurre fuera de la app (el aviso flotante con otra app delante, la pantalla bloqueada) no lo ven estos tests: se comprueba a mano.
