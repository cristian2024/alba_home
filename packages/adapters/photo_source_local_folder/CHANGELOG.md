# Changelog

## 0.1.1 - 2026-12-08

### Corregido

- Test de contrato intermitente: la foto de prueba se escribe en un archivo oculto y se mueve a su sitio ya fechada, para que la revisión periódica no la vea con la fecha de ahora.

## 0.1.0 - 2026-12-07

### Añadido

- `LocalFolderPhotoSource`: `PhotoSource` sobre una carpeta local y sus subcarpetas, con revisión periódica.
- `StoragePermission` sobre `permission_handler`.
- `NativePhotoFolder`: abre la carpeta en el gestor de archivos, con un plugin de Android propio.
- `PhotoSourceLocalFolderModule`, que registra la fuente y la carpeta sobre `Alba/Fotos`.
