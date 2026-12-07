import 'package:core_audio/core_audio.dart';
import 'package:equatable/equatable.dart';

/// Un sonido del selector: su identificador y su audio. Los textos y el icono
/// los pone la presentación según el [id].
class AmbientSound extends Equatable {
  const AmbientSound({required this.id, required this.asset});

  final String id;

  /// Ruta del asset (`packages/plugin_ambient_sounds/assets/sounds/rain.ogg`).
  final String asset;

  AudioTrack get track => AudioTrack(id: id, asset: asset);

  @override
  List<Object?> get props => <Object?>[id, asset];
}

/// Los ocho sonidos de 04.1, en su orden. Se generan con
/// `tool/generate_sounds.py`.
abstract final class AmbientSoundCatalog {
  static const String rain = 'rain';
  static const String waves = 'waves';
  static const String fan = 'fan';
  static const String brownNoise = 'brown_noise';
  static const String wind = 'wind';
  static const String fireplace = 'fireplace';
  static const String storm = 'storm';
  static const String crickets = 'crickets';

  static const String _assets = 'packages/plugin_ambient_sounds/assets/sounds';

  static const List<AmbientSound> standard = <AmbientSound>[
    AmbientSound(id: rain, asset: '$_assets/rain.ogg'),
    AmbientSound(id: waves, asset: '$_assets/waves.ogg'),
    AmbientSound(id: fan, asset: '$_assets/fan.ogg'),
    AmbientSound(id: brownNoise, asset: '$_assets/brown_noise.ogg'),
    AmbientSound(id: wind, asset: '$_assets/wind.ogg'),
    AmbientSound(id: fireplace, asset: '$_assets/fireplace.ogg'),
    AmbientSound(id: storm, asset: '$_assets/storm.ogg'),
    AmbientSound(id: crickets, asset: '$_assets/crickets.ogg'),
  ];
}
