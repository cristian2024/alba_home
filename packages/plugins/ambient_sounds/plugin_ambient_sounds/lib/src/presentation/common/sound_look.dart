import 'package:design_system/design_system.dart';

import '../../domain/ambient_sound.dart';
import '../../i18n/strings.g.dart';

/// Icono, nombre y detalle de cada sonido, según su id.
abstract final class SoundLook {
  static AppIconData icon(String? id) => switch (id) {
    AmbientSoundCatalog.rain => AppIcons.rain,
    AmbientSoundCatalog.waves => AppIcons.waves,
    AmbientSoundCatalog.fan => AppIcons.fan,
    AmbientSoundCatalog.brownNoise => AppIcons.noise,
    AmbientSoundCatalog.wind => AppIcons.wind,
    AmbientSoundCatalog.fireplace => AppIcons.flame,
    AmbientSoundCatalog.storm => AppIcons.storm,
    AmbientSoundCatalog.crickets => AppIcons.sprout,
    _ => AppIcons.volume,
  };

  static String name(String? id) => _texts(id)?.name ?? id ?? '';

  static String detail(String? id) => _texts(id)?.detail ?? '';

  static ({String name, String detail})? _texts(String? id) {
    final SoundsTranslations$sounds$catalog$es catalog =
        soundsStrings.sounds.catalog;
    return switch (id) {
      AmbientSoundCatalog.rain => (
        name: catalog.rain.name,
        detail: catalog.rain.detail,
      ),
      AmbientSoundCatalog.waves => (
        name: catalog.waves.name,
        detail: catalog.waves.detail,
      ),
      AmbientSoundCatalog.fan => (
        name: catalog.fan.name,
        detail: catalog.fan.detail,
      ),
      AmbientSoundCatalog.brownNoise => (
        name: catalog.brownNoise.name,
        detail: catalog.brownNoise.detail,
      ),
      AmbientSoundCatalog.wind => (
        name: catalog.wind.name,
        detail: catalog.wind.detail,
      ),
      AmbientSoundCatalog.fireplace => (
        name: catalog.fireplace.name,
        detail: catalog.fireplace.detail,
      ),
      AmbientSoundCatalog.storm => (
        name: catalog.storm.name,
        detail: catalog.storm.detail,
      ),
      AmbientSoundCatalog.crickets => (
        name: catalog.crickets.name,
        detail: catalog.crickets.detail,
      ),
      _ => null,
    };
  }
}
