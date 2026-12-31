/// Qué idioma usar al arrancar.
abstract final class PreferredLanguage {
  /// El elegido ([saved]) si Alba lo tiene ([supported]); si no, el del
  /// sistema ([system]). Un idioma guardado que ya no existe no rompe nada.
  static String resolve({required String? saved, required String system, required Iterable<String> supported}) =>
      saved != null && supported.contains(saved) ? saved : system;
}
