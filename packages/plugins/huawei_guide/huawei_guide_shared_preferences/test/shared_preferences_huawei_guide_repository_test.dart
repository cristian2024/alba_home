import 'package:core_di/core_di.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:huawei_guide_domain/huawei_guide_domain.dart';
import 'package:huawei_guide_domain/testing.dart';
import 'package:huawei_guide_shared_preferences/huawei_guide_shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

void main() {
  setUp(() => SharedPreferencesAsyncPlatform.instance = InMemorySharedPreferencesAsync.empty());

  huaweiGuideRepositoryContract(
    'SharedPreferencesHuaweiGuideRepository',
    create: () async => SharedPreferencesHuaweiGuideRepository(),
  );

  test('el módulo registra el repositorio', () async {
    final ServiceLocator services = ServiceLocator();
    await const HuaweiGuideSharedPreferences().register(services);

    expect(services.get<HuaweiGuideRepository>(), isA<SharedPreferencesHuaweiGuideRepository>());
    await services.reset();
  });
}
