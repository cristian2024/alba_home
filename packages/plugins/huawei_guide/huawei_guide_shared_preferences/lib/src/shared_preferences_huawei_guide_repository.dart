import 'package:huawei_guide_domain/huawei_guide_domain.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Las claves en shared_preferences.
abstract final class HuaweiGuideKeys {
  static const String done = 'huawei_guide.done';
}

/// [HuaweiGuideRepository] sobre shared_preferences. Pasa
/// `huaweiGuideRepositoryContract`.
class SharedPreferencesHuaweiGuideRepository implements HuaweiGuideRepository {
  SharedPreferencesHuaweiGuideRepository({SharedPreferencesAsync? preferences})
      : _preferences = preferences ?? SharedPreferencesAsync();

  final SharedPreferencesAsync _preferences;

  @override
  Future<bool> isDone() async => await _preferences.getBool(HuaweiGuideKeys.done) ?? false;

  @override
  Future<void> setDone(bool done) => _preferences.setBool(HuaweiGuideKeys.done, done);
}
