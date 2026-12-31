import 'package:language_domain/language_domain.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Las claves en shared_preferences.
abstract final class LanguagePreferenceKeys {
  static const String languageCode = 'language.code';
}

/// [LanguagePreferenceRepository] sobre shared_preferences. Pasa
/// `languagePreferenceRepositoryContract`.
class SharedPreferencesLanguagePreferenceRepository implements LanguagePreferenceRepository {
  SharedPreferencesLanguagePreferenceRepository({SharedPreferencesAsync? preferences})
      : _preferences = preferences ?? SharedPreferencesAsync();

  final SharedPreferencesAsync _preferences;

  @override
  Future<String?> get() => _preferences.getString(LanguagePreferenceKeys.languageCode);

  @override
  Future<void> save(String languageCode) => _preferences.setString(LanguagePreferenceKeys.languageCode, languageCode);
}
