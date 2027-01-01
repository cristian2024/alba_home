import 'package:equatable/equatable.dart';

/// Una hora ya escrita, con las cifras y «a. m.» o «p. m.» por separado para
/// poder pintarlo más pequeño.
class TimeText extends Equatable {
  const TimeText(this.digits, [this.period]);

  /// «18:30» o «6:30».
  final String digits;

  /// «a. m.» o «p. m.»; `null` con 24 horas.
  final String? period;

  /// Entre las cifras y el periodo: no se separan al cambiar de línea.
  static const String separator = '\u00A0';

  /// Todo seguido: «6:30 p. m.».
  String get full => period == null ? digits : '$digits$separator$period';

  @override
  List<Object?> get props => <Object?>[digits, period];

  @override
  bool get stringify => true;
}
