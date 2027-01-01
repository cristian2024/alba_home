import 'package:core_audio/core_audio.dart';

/// El sonido del temporizador, que trae el plugin.
abstract final class KitchenSound {
  /// Asset tal como lo resuelve Flutter desde la app.
  static const String asset =
      'packages/plugin_kitchen_timer/assets/sounds/kitchen.wav';

  static const AudioTrack track = AudioTrack(id: 'kitchen', asset: asset);
}
