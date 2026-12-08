import 'package:core_di/core_di.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:photo_frame_domain/photo_frame_domain.dart';
import 'package:photo_frame_domain/testing.dart';
import 'package:photo_frame_shared_preferences/photo_frame_shared_preferences.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

void main() {
  setUp(() => SharedPreferencesAsyncPlatform.instance = InMemorySharedPreferencesAsync.empty());

  photoFrameRepositoryContract(
    'SharedPreferencesPhotoFrameRepository',
    create: () async => SharedPreferencesPhotoFrameRepository(),
  );

  test('lo que ya no vale se lee como lo de por defecto', () async {
    final SharedPreferencesAsync preferences = SharedPreferencesAsync();
    await preferences.setString(PhotoFramePreferencesKeys.interval, 'minutes2');
    await preferences.setString(PhotoFramePreferencesKeys.order, 'byColor');
    await preferences.setBool(PhotoFramePreferencesKeys.showPhotos, false);

    final PhotoFrameSettings read = await SharedPreferencesPhotoFrameRepository(preferences: preferences).getSettings();

    expect(read, const PhotoFrameSettings(showPhotos: false));
  });

  test('el módulo registra el repositorio', () async {
    final ServiceLocator services = ServiceLocator();
    await const PhotoFrameSharedPreferences().register(services);

    expect(services.get<PhotoFrameRepository>(), isA<SharedPreferencesPhotoFrameRepository>());
    await services.reset();
  });
}
