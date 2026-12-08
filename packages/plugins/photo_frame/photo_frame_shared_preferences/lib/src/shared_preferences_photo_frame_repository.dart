import 'package:photo_frame_domain/photo_frame_domain.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Las claves en shared_preferences.
abstract final class PhotoFramePreferencesKeys {
  static const String interval = 'photo_frame.interval';
  static const String order = 'photo_frame.order';
  static const String showPhotos = 'photo_frame.show_photos';
  static const String photoId = 'photo_frame.photo_id';
  static const String shownAt = 'photo_frame.shown_at';
  static const String round = 'photo_frame.round';
}

/// [PhotoFrameRepository] sobre shared_preferences. Pasa
/// `photoFrameRepositoryContract`.
///
/// Un valor guardado que ya no vale (un intervalo u orden que ya no existe)
/// se lee como el de por defecto.
class SharedPreferencesPhotoFrameRepository implements PhotoFrameRepository {
  SharedPreferencesPhotoFrameRepository({SharedPreferencesAsync? preferences})
      : _preferences = preferences ?? SharedPreferencesAsync();

  final SharedPreferencesAsync _preferences;

  @override
  Future<PhotoFrameSettings> getSettings() async {
    final String? interval = await _preferences.getString(PhotoFramePreferencesKeys.interval);
    final String? order = await _preferences.getString(PhotoFramePreferencesKeys.order);
    final bool? showPhotos = await _preferences.getBool(PhotoFramePreferencesKeys.showPhotos);
    return PhotoFrameSettings(
      interval: _byName(PhotoInterval.values, interval) ?? PhotoInterval.standard,
      order: _byName(PhotoOrder.values, order) ?? PhotoOrder.standard,
      showPhotos: showPhotos ?? true,
    );
  }

  @override
  Future<void> saveSettings(PhotoFrameSettings settings) async {
    await _preferences.setString(PhotoFramePreferencesKeys.interval, settings.interval.name);
    await _preferences.setString(PhotoFramePreferencesKeys.order, settings.order.name);
    await _preferences.setBool(PhotoFramePreferencesKeys.showPhotos, settings.showPhotos);
  }

  @override
  Future<SlideshowProgress> getProgress() async {
    final String? photoId = await _preferences.getString(PhotoFramePreferencesKeys.photoId);
    final int? shownAt = await _preferences.getInt(PhotoFramePreferencesKeys.shownAt);
    final int? round = await _preferences.getInt(PhotoFramePreferencesKeys.round);
    return SlideshowProgress(
      photoId: photoId,
      shownAt: shownAt == null ? null : DateTime.fromMillisecondsSinceEpoch(shownAt, isUtc: true),
      round: round ?? 0,
    );
  }

  @override
  Future<void> saveProgress(SlideshowProgress progress) async {
    final String? photoId = progress.photoId;
    final DateTime? shownAt = progress.shownAt;
    if (photoId == null) {
      await _preferences.remove(PhotoFramePreferencesKeys.photoId);
    } else {
      await _preferences.setString(PhotoFramePreferencesKeys.photoId, photoId);
    }
    if (shownAt == null) {
      await _preferences.remove(PhotoFramePreferencesKeys.shownAt);
    } else {
      await _preferences.setInt(PhotoFramePreferencesKeys.shownAt, shownAt.millisecondsSinceEpoch);
    }
    await _preferences.setInt(PhotoFramePreferencesKeys.round, progress.round);
  }

  static T? _byName<T extends Enum>(List<T> values, String? name) {
    for (final T value in values) {
      if (value.name == name) {
        return value;
      }
    }
    return null;
  }
}
