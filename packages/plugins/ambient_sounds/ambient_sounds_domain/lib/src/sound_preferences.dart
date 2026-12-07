import 'package:equatable/equatable.dart';

import 'sleep_timer.dart';
import 'sound_volume.dart';

/// Lo que se recuerda entre una noche y otra: el último sonido, el volumen y
/// el apagado elegido.
class SoundPreferences extends Equatable {
  SoundPreferences({this.lastSoundId, SoundVolume? volume, this.timer = SleepTimerOption.standard})
      : volume = volume ?? SoundVolume.standard();

  /// El último sonido que se puso, o `null` si nunca se puso ninguno.
  final String? lastSoundId;

  final SoundVolume volume;

  final SleepTimerOption timer;

  SoundPreferences copyWith({String? lastSoundId, SoundVolume? volume, SleepTimerOption? timer}) => SoundPreferences(
        lastSoundId: lastSoundId ?? this.lastSoundId,
        volume: volume ?? this.volume,
        timer: timer ?? this.timer,
      );

  @override
  List<Object?> get props => <Object?>[lastSoundId, volume, timer];

  @override
  bool get stringify => true;
}
