/// Si la app puede leer las fotos.
enum PhotoAccess {
  /// Puede leerlas.
  granted,

  /// No puede, pero se puede pedir el permiso.
  denied,

  /// No puede y el sistema ya no muestra la petición: el permiso se da en
  /// los ajustes del sistema.
  blocked;

  bool get isGranted => this == PhotoAccess.granted;
}
