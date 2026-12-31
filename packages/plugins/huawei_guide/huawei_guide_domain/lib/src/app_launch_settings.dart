/// La pantalla de EMUI donde se decide qué apps puede cerrar el sistema
/// (*Batería › Inicio de aplicaciones*).
///
/// Sin tests de contrato: lo que pasa al abrirla depende del sistema (qué
/// pantalla hay, qué deja abrir), y eso solo se comprueba en el teléfono.
abstract interface class AppLaunchSettings {
  /// La abre. Devuelve `false` si el teléfono no tiene ninguna pantalla que
  /// sirva (no es un Huawei o EMUI la movió).
  Future<bool> open();
}
