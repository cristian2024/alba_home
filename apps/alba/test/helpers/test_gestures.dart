import 'package:flutter_test/flutter_test.dart';

/// Tiempos y gestos de los tests de la app.
abstract final class TestGestures {
  /// Más de lo que dura cualquier transición entre pantallas.
  static const Duration transition = Duration(milliseconds: 500);

  /// Mantener la hora hasta que se abre Ajustes (2 s).
  static const Duration holdClock = Duration(milliseconds: 2100);

  /// Mantener «Mantén para apagar» hasta que apaga la alarma (1 s).
  static const Duration holdDismiss = Duration(milliseconds: 1100);

  /// Justo antes y justo después de volver solo al reloj.
  static const Duration beforeIdle = Duration(seconds: 59);
  static const Duration afterIdle = Duration(seconds: 61);

  /// Deslizar hasta el modo de la izquierda o el de la derecha.
  static const Offset toPreviousMode = Offset(300, 0);
  static const Offset toNextMode = Offset(-300, 0);
  static const double flingSpeed = 1000;

  /// Turnos que tardan los streams en llegar encadenados a la pantalla.
  static const int _streamTurns = 8;

  static Future<void> pumpStreams(WidgetTester tester) async {
    for (int turn = 0; turn < _streamTurns; turn++) {
      await tester.pump();
    }
  }
}
