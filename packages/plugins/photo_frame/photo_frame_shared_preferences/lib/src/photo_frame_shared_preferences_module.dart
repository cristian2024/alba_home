import 'package:core_di/core_di.dart';
import 'package:photo_frame_domain/photo_frame_domain.dart';

import 'shared_preferences_photo_frame_repository.dart';

/// Registra [PhotoFrameRepository] sobre shared_preferences.
class PhotoFrameSharedPreferences implements DependencyModule {
  const PhotoFrameSharedPreferences();

  @override
  Future<void> register(ServiceLocator services) async =>
      services.registerSingleton<PhotoFrameRepository>(SharedPreferencesPhotoFrameRepository());
}
