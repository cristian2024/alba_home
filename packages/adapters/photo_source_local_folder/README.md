# photo_source_local_folder

Adaptador de `core_photo_source` sobre una carpeta local. Por defecto, `Alba/Fotos` en el almacenamiento compartido del teléfono, que se ve así al conectarlo por USB.

## Contenido

- `LocalFolderPhotoSource`: lee la carpeta y sus subcarpetas al suscribirse y cada 5 segundos (`checkEvery`), porque las fotos que llegan por USB no avisan. Con permiso, crea la carpeta si no existe. Lee `.jpg`, `.jpeg`, `.png` y `.webp` y salta los archivos ocultos, como los `._` que deja macOS. El `id` de cada foto es su ruta relativa a la carpeta.
- `StoragePermission` y `PermissionHandlerStoragePermission`: el permiso de almacenamiento con `permission_handler`. Si está bloqueado, `requestAccess` abre los ajustes de la app.
- `NativePhotoFolder`: `PhotoFolder` de Android, con un plugin propio (canal `alba/photo_folder`). Abre la carpeta en el gestor de archivos de Android si entiende carpetas; si no, la raíz del almacenamiento o, como último recurso, el gestor de Huawei (`com.huawei.hidisk`), que abre donde se quedó. Crea la carpeta si no existe.
- `PhotoSourceLocalFolderModule`: registra `PhotoSource` y `PhotoFolder` en DI.

## Android

La app declara en su manifiesto:

```xml
<uses-permission android:name="android.permission.READ_EXTERNAL_STORAGE" />
<uses-permission android:name="android.permission.WRITE_EXTERNAL_STORAGE" />
<application android:requestLegacyExternalStorage="true" ...>
```

`requestLegacyExternalStorage` deja leer la carpeta compartida con rutas en Android 10. En Android 11 o posterior se necesitaría otro adaptador (por ejemplo, sobre MediaStore).

## Tests

Pasa `photoSourceContract` sobre una carpeta temporal con un permiso falso. `NativePhotoFolder` se prueba con el canal simulado; abrir de verdad solo se comprueba en el teléfono.

```sh
flutter test
```
