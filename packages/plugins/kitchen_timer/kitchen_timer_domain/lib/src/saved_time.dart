import 'package:equatable/equatable.dart';

/// Un tiempo guardado («Pasta · 10 min»): se ofrece como ficha para empezar
/// un temporizador de un toque.
class SavedTime extends Equatable {
  /// Lanza [ArgumentError] si [name] está vacío, si [duration] no es
  /// positiva o si [lastUsedAt] no está en UTC.
  SavedTime({required this.id, required this.name, required this.duration, required this.lastUsedAt}) {
    if (name.trim().isEmpty) {
      throw ArgumentError.value(name, 'name', 'no puede estar vacío');
    }
    if (duration <= Duration.zero) {
      throw ArgumentError.value(duration, 'duration', 'debe ser positiva');
    }
    if (!lastUsedAt.isUtc) {
      throw ArgumentError.value(lastUsedAt, 'lastUsedAt', 'debe estar en UTC');
    }
  }

  /// UUID v4.
  final String id;
  final String name;
  final Duration duration;

  /// La última vez que se usó, en UTC. Los más recientes van primero.
  final DateTime lastUsedAt;

  /// Si se llama como [other], sin distinguir mayúsculas ni espacios de los
  /// extremos («pasta » y «Pasta» son el mismo tiempo).
  bool isNamed(String other) => _key(name) == _key(other);

  /// El mismo tiempo, usado en [at] con [duration].
  SavedTime usedFor(Duration duration, DateTime at) =>
      SavedTime(id: id, name: name, duration: duration, lastUsedAt: at.toUtc());

  /// El mismo tiempo con otro [name] y otra [duration]; conserva cuándo se
  /// usó, así que no cambia de sitio entre las fichas.
  SavedTime edited({required String name, required Duration duration}) =>
      SavedTime(id: id, name: name.trim(), duration: duration, lastUsedAt: lastUsedAt);

  static String _key(String name) => name.trim().toLowerCase();

  @override
  List<Object?> get props => <Object?>[id, name, duration, lastUsedAt];

  @override
  bool get stringify => true;
}
