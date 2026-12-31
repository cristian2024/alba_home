import 'package:core_di/core_di.dart';
import 'package:language_domain/language_domain.dart';

import 'shared_preferences_language_preference_repository.dart';

/// Registra [LanguagePreferenceRepository] sobre shared_preferences.
class LanguageSharedPreferences implements DependencyModule {
  const LanguageSharedPreferences();

  @override
  Future<void> register(ServiceLocator services) async =>
      services.registerSingleton<LanguagePreferenceRepository>(SharedPreferencesLanguagePreferenceRepository());
}
