import 'package:core_di/core_di.dart';
import 'package:time_format_domain/time_format_domain.dart';

import 'shared_preferences_time_format_repository.dart';

/// Registra [TimeFormatRepository] sobre shared_preferences.
class TimeFormatSharedPreferences implements DependencyModule {
  const TimeFormatSharedPreferences();

  @override
  Future<void> register(ServiceLocator services) async =>
      services.registerSingleton<TimeFormatRepository>(
        SharedPreferencesTimeFormatRepository(),
      );
}
