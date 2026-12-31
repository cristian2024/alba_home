import 'dart:convert';

import 'package:core_ui/core_ui.dart';
import 'package:flutter/services.dart';

/// Las listas (los días y los meses) como mapas por posición, que es lo que
/// sabe comparar `translationProblems`.
Object? withoutLists(Object? node) => switch (node) {
  final Map<String, Object?> map => <String, Object?>{
    for (final MapEntry<String, Object?> entry in map.entries)
      entry.key: withoutLists(entry.value),
  },
  final List<Object?> list => <String, Object?>{
    for (int i = 0; i < list.length; i++) '$i': withoutLists(list[i]),
  },
  _ => node,
};

/// Claves de los textos de [node] que se pueden pedir sin datos, como las
/// escribe slang (`key_case: camel`). Fuera quedan los que llevan parámetros,
/// los plurales y las listas.
Iterable<String> plainKeys(
  Map<String, Object?> node, [
  String prefix = '',
]) sync* {
  for (final MapEntry<String, Object?> entry in node.entries) {
    final String key = '$prefix${_camel(entry.key)}';
    final Object? value = entry.value;
    if (value is Map<String, Object?>) {
      if (!value.containsKey('other')) {
        yield* plainKeys(value, '$key.');
      }
    } else if (value is String && !value.contains('{')) {
      yield key;
    }
  }
}

String _camel(String key) => key.replaceAllMapped(
  RegExp(r'_+([a-zA-Z0-9])'),
  (Match match) => match.group(1)!.toUpperCase(),
);

/// Los textos de la app para [packageName].
Future<Map<String, Object?>> appTranslations(
  AssetBundle bundle,
  String packageName,
  String languageCode,
) async =>
    jsonDecode(
          await bundle.loadString(translationAsset(packageName, languageCode)),
        )
        as Map<String, Object?>;
