import 'package:core_di/core_di.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:time_format_domain/time_format_domain.dart';
import 'package:time_format_domain/testing.dart';
import 'package:time_format_shared_preferences/time_format_shared_preferences.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

void main() {
  setUp(
    () => SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty(),
  );

  timeFormatRepositoryContract(
    'SharedPreferencesTimeFormatRepository',
    create: () async => SharedPreferencesTimeFormatRepository(),
  );

  test('un formato que no conoce cuenta como no haber elegido', () async {
    await SharedPreferencesAsync().setString(TimeFormatKeys.format, 'otro');

    expect(await SharedPreferencesTimeFormatRepository().get(), isNull);
  });

  test('el módulo registra el repositorio', () async {
    final ServiceLocator services = ServiceLocator();
    await const TimeFormatSharedPreferences().register(services);

    expect(
      services.get<TimeFormatRepository>(),
      isA<SharedPreferencesTimeFormatRepository>(),
    );
    await services.reset();
  });
}
