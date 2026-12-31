/// Dónde se guarda si el usuario ya completó la guía de Huawei (08.5). Toda
/// implementación pasa `huaweiGuideRepositoryContract` de
/// `package:huawei_guide_domain/testing.dart`.
///
/// Android no deja a una app leer el ajuste de EMUI, así que «hecha» es lo
/// que dice el usuario con «Ya lo hice».
abstract interface class HuaweiGuideRepository {
  /// Si la completó; `false` si aún no dijo nada.
  Future<bool> isDone();

  Future<void> setDone(bool done);
}
