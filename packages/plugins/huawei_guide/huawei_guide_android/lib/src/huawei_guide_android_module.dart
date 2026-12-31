import 'package:core_di/core_di.dart';
import 'package:huawei_guide_domain/huawei_guide_domain.dart';

import 'android_app_launch_settings.dart';

/// Registra [AppLaunchSettings] de Android.
class HuaweiGuideAndroidModule implements DependencyModule {
  const HuaweiGuideAndroidModule();

  @override
  Future<void> register(ServiceLocator services) async =>
      services.registerSingleton<AppLaunchSettings>(const AndroidAppLaunchSettings());
}
