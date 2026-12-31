import 'dart:convert';

import 'package:flutter/services.dart';

/// Los textos de la app con [mark] delante de cada uno: lo que se vea sin la
/// marca no sale de la app.
class MarkedAssetBundle extends CachingAssetBundle {
  MarkedAssetBundle(this._bundle);

  static const String mark = '§';

  final AssetBundle _bundle;

  @override
  Future<ByteData> load(String key) async {
    final Object? marked = _markTexts(
      jsonDecode(await _bundle.loadString(key)),
    );
    return ByteData.sublistView(utf8.encode(jsonEncode(marked)));
  }

  static Object? _markTexts(Object? node) => switch (node) {
    final Map<String, Object?> map => <String, Object?>{
      for (final MapEntry<String, Object?> entry in map.entries)
        entry.key: _markTexts(entry.value),
    },
    final List<Object?> list => <Object?>[
      for (final Object? item in list) _markTexts(item),
    ],
    final String text => '$mark$text',
    _ => node,
  };
}
