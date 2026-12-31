import '../i18n/strings.g.dart';

/// El nombre de cada idioma en su propio idioma («Español», «English»), igual
/// lo lea quien lo lea.
abstract final class LanguageNames {
  /// El nombre de [code]; si Alba no lo conoce, el propio código.
  static String of(String code) {
    final LanguageTranslations$language$names$es names = languageStrings.language.names;
    return switch (code) {
      'es' => names.es,
      'en' => names.en,
      _ => code,
    };
  }
}
