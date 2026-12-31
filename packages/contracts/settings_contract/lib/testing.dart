/// Dobles de prueba y tests de contrato de `settings_contract`.
library;

import 'dart:async';

import 'settings_contract.dart';

export 'src/testing/settings_summary_query_contract.dart';

/// [SettingsSummaryQuery] en memoria: el test fija el resumen. Cumple
/// `settingsSummaryQueryContract`.
class InMemorySettingsSummaryQuery implements SettingsSummaryQuery {
  InMemorySettingsSummaryQuery(SettingsSummary summary) : _summary = summary;

  final StreamController<SettingsSummary> _changes = StreamController<SettingsSummary>.broadcast();
  SettingsSummary _summary;

  SettingsSummary get summary => _summary;

  set summary(SettingsSummary value) {
    _summary = value;
    _changes.add(value);
  }

  @override
  Stream<SettingsSummary> watchSettingsSummary() {
    StreamSubscription<SettingsSummary>? subscription;
    late final StreamController<SettingsSummary> controller;
    controller = StreamController<SettingsSummary>(
      onListen: () {
        controller.add(_summary);
        subscription = _changes.stream.listen(controller.add, onDone: controller.close);
      },
      // No devuelve el futuro de cancel(): `first` lo esperaría y, con el
      // reloj simulado de testWidgets, no se completa.
      onCancel: () {
        unawaited(subscription?.cancel());
      },
    );
    return controller.stream;
  }

  /// Cierra el stream.
  Future<void> close() => _changes.close();
}
