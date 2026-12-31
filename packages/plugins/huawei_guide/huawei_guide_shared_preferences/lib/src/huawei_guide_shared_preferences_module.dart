import 'package:core_di/core_di.dart';
import 'package:huawei_guide_domain/huawei_guide_domain.dart';

import 'shared_preferences_huawei_guide_repository.dart';

/// Registra [HuaweiGuideRepository] sobre shared_preferences.
class HuaweiGuideSharedPreferences implements DependencyModule {
  const HuaweiGuideSharedPreferences();

  @override
  Future<void> register(ServiceLocator services) async =>
      services.registerSingleton<HuaweiGuideRepository>(SharedPreferencesHuaweiGuideRepository());
}
