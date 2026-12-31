import 'package:flutter/widgets.dart';

/// Esperas y gestos de los tests en el teléfono, donde el tiempo es real.
abstract final class PhoneTimings {
  /// Lo que se espera a que aparezca algo que ya debería estar.
  static const Duration appears = Duration(seconds: 15);

  /// Lo que falta para que suene la alarma: da tiempo a arrancar Alba.
  static const Duration alarmIn = Duration(seconds: 12);

  /// Los recordatorios van al minuto: con esto quedan al menos 10 s para
  /// arrancar Alba.
  static const Duration reminderIn = Duration(seconds: 70);
  static const Duration kitchenTimer = Duration(seconds: 6);
  static const Duration snooze = Duration(minutes: 1);

  /// Lo máximo que se espera a un aviso que suena en segundos.
  static const Duration ringsSoon = Duration(seconds: 30);

  /// Lo máximo que se espera a uno que suena en el minuto siguiente.
  static const Duration ringsInAMinute = Duration(seconds: 90);

  /// Mantener la hora hasta que se abre Ajustes (2 s).
  static const Duration holdClock = Duration(milliseconds: 2200);

  /// Mantener «Mantén para apagar» hasta que apaga la alarma (1 s).
  static const Duration holdDismiss = Duration(milliseconds: 1200);

  /// Deslizar al modo de la derecha.
  static const Offset toNextMode = Offset(-400, 0);
  static const double flingSpeed = 1500;

  /// Un punto de la cabecera de Cocina sin nada que tocar.
  static const Offset kitchenHeader = Offset(600, 60);
}
