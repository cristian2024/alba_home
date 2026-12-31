import 'package:core_di/core_di.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:language_domain/language_domain.dart';
import 'package:language_domain/testing.dart';
import 'package:language_shared_preferences/language_shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

void main() {
  setUp(() => SharedPreferencesAsyncPlatform.instance = InMemorySharedPreferencesAsync.empty());

  languagePreferenceRepositoryContract(
    'SharedPreferencesLanguagePreferenceRepository',
    create: () async => SharedPreferencesLanguagePreferenceRepository(),
  );

  test('el módulo registra el repositorio', () async {
    final ServiceLocator services = ServiceLocator();
    await const LanguageSharedPreferences().register(services);

    expect(services.get<LanguagePreferenceRepository>(), isA<SharedPreferencesLanguagePreferenceRepository>());
    await services.reset();
  });
}
