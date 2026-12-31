import 'package:ambient_sounds_domain/ambient_sounds_domain.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:wall_clock/wall_clock.dart';

import '../../domain/ambient_sounds_service.dart';
import '../../i18n/strings.g.dart';
import '../ambient_sounds_routes.dart';
import 'sound_look.dart';
import 'sounds_format.dart';

/// El bloque del reloj mientras suena un sonido (04.4n): lo que falta para el
/// apagado y el sonido. Tocarlo abre los sonidos.
abstract final class SoundsAmbient {
  static const String sourceId = 'ambient_sounds';
  static const String statusId = 'ambient_sounds.playing';

  /// Delante de la próxima alarma (11): a su izquierda, como en 04.4n.
  static const int priority = 10;

  static List<AmbientStatus> statuses(
    AmbientSoundsSnapshot snapshot,
    WallClock wallClock,
  ) {
    final SoundSession session = snapshot.session;
    if (!session.isPlaying) {
      return const <AmbientStatus>[];
    }
    final SoundsTranslations$sounds$block$es block = soundsStrings.sounds.block;
    final String name = SoundLook.name(session.soundId);
    final Duration? remaining = session.remainingAt(snapshot.now);
    final String? left = remaining == null
        ? null
        : SoundsFormat.left(remaining);
    return <AmbientStatus>[
      AmbientStatus(
        id: statusId,
        sourceId: sourceId,
        icon: SoundLook.icon(session.soundId).iconData,
        label: left ?? name,
        detail: left == null ? block.playing : name,
        semanticLabel: left == null
            ? block.semanticForever(sound: name)
            : block.semantic(sound: name, left: left),
        priority: priority,
        route: AmbientSoundsRoutes.base,
      ),
    ];
  }
}
