import 'package:equatable/equatable.dart';

/// Una foto de la fuente.
class PhotoFile extends Equatable {
  PhotoFile({required this.id, required this.path, required DateTime modifiedAt}) : modifiedAt = modifiedAt.toUtc();

  /// Identificador estable dentro de la fuente: el nombre del archivo
  /// relativo a la carpeta. Sobrevive a reinstalar la app, porque las fotos
  /// siguen en la misma carpeta.
  final String id;

  /// Ruta absoluta del archivo.
  final String path;

  /// Última modificación, en UTC.
  final DateTime modifiedAt;

  @override
  List<Object?> get props => <Object?>[id, path, modifiedAt];

  @override
  bool get stringify => true;
}
