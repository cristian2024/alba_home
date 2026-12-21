import 'package:equatable/equatable.dart';

/// El resumen de una sección de Ajustes (08.1): «2 activas · próxima a las
/// 6:30».
class SettingsSummary extends Equatable {
  const SettingsSummary(this.text, {this.attention = false});

  /// El texto, ya traducido al idioma actual.
  final String text;

  /// Si la sección pide que el usuario haga algo («Pendiente ·
  /// recomendado»): la fila se resalta.
  final bool attention;

  @override
  List<Object?> get props => <Object?>[text, attention];

  @override
  bool get stringify => true;
}
