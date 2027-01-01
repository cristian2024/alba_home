import 'package:shared_preferences/shared_preferences.dart';
import 'package:time_format_domain/time_format_domain.dart';

/// Las claves en shared_preferences.
abstract final class TimeFormatKeys {
  static const String format = 'timeFormat.format';
}

/// [TimeFormatRepository] sobre shared_preferences: guarda el nombre del
/// formato. Pasa `timeFormatRepositoryContract`.
class SharedPreferencesTimeFormatRepository implements TimeFormatRepository {
  SharedPreferencesTimeFormatRepository({SharedPreferencesAsync? preferences})
    : _preferences = preferences ?? SharedPreferencesAsync();

  final SharedPreferencesAsync _preferences;

  /// Un nombre que Alba no conoce cuenta como no haber elegido.
  @override
  Future<TimeFormat?> get() async => TimeFormat.values
      .asNameMap()[await _preferences.getString(TimeFormatKeys.format)];

  @override
  Future<void> save(TimeFormat format) =>
      _preferences.setString(TimeFormatKeys.format, format.name);
}
