import 'package:alba/src/alba_composition.dart';
import 'package:alba/src/i18n/injected_translations.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:core_di/core_di.dart';
import 'package:core_ui/core_ui.dart';
import 'package:core_ui/testing.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers/app_translations.dart';

/// Paquete Dart de cada nombre de [injectedTranslationPackages], para leer
/// sus JSON: el de un plugin es `plugin_<id>`.
String _dartPackage(String packageName) =>
    packageName == 'core_ui' ? packageName : 'plugin_$packageName';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  List<HomePlugin> createPlugins(LocalizationCoordinator localization) =>
      <HomePlugin>[
        for (final AlbaPluginFactory create in albaPlugins)
          create(ServiceLocator(), localization),
      ];

  test('la app inyecta los textos de todos sus plugins', () {
    expect(
      injectedTranslationPackages,
      unorderedEquals(<String>[
        'core_ui',
        for (final HomePlugin plugin in createPlugins(
          LocalizationCoordinator(),
        ))
          plugin.id,
      ]),
    );
  });

  group('la app define todos los textos', () {
    for (final String packageName in injectedTranslationPackages) {
      for (final String languageCode
          in LocalizationCoordinator.supportedLanguageCodes) {
        final String asset = translationAsset(packageName, languageCode);

        test('$asset tiene las claves y los parámetros del paquete', () async {
          final Object? package = withoutLists(
            packageTranslations(_dartPackage(packageName), languageCode),
          );
          final Object? app = withoutLists(
            await appTranslations(rootBundle, packageName, languageCode),
          );

          expect(
            translationProblems(
              package! as Map<String, Object?>,
              app! as Map<String, Object?>,
            ),
            isEmpty,
          );
        });
      }
    }
  });
}
