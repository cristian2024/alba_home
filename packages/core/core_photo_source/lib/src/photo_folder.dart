/// La carpeta de donde salen las fotos, para abrirla en el gestor de archivos
/// del aparato (mover fotos que ya están en el teléfono, borrar alguna).
///
/// No trae tests de contrato: lo único que hace es pedir a otra app que abra
/// la carpeta, y eso solo se comprueba en el aparato. El doble en memoria es
/// `InMemoryPhotoFolder` de `package:core_photo_source/testing.dart`.
abstract interface class PhotoFolder {
  /// Abre la carpeta en otra app. Devuelve `false` si ninguna puede abrirla.
  Future<bool> open();
}
