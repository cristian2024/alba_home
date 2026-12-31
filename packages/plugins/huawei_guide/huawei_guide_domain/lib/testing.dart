/// Dobles de prueba y tests de contrato de `huawei_guide_domain`.
library;

import 'huawei_guide_domain.dart';

export 'src/testing/huawei_guide_repository_contract.dart';

/// [HuaweiGuideRepository] en memoria. Cumple
/// `huaweiGuideRepositoryContract`.
class InMemoryHuaweiGuideRepository implements HuaweiGuideRepository {
  InMemoryHuaweiGuideRepository({bool done = false}) : _done = done;

  bool _done;

  @override
  Future<bool> isDone() async => _done;

  @override
  Future<void> setDone(bool done) async => _done = done;
}

/// [AppLaunchSettings] en memoria: cuenta las veces que se abrió y devuelve
/// [opens].
class InMemoryAppLaunchSettings implements AppLaunchSettings {
  InMemoryAppLaunchSettings({this.opens = true});

  /// Lo que devuelve [open]: si el teléfono tiene la pantalla.
  bool opens;

  /// Cuántas veces se pidió abrirla.
  int openCount = 0;

  @override
  Future<bool> open() async {
    openCount++;
    return opens;
  }
}
