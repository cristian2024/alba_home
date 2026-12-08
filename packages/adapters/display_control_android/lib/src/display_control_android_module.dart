import 'package:core_di/core_di.dart';
import 'package:core_display/core_display.dart';

import 'android_display_control.dart';
import 'display_backend.dart';

/// Registra [DisplayControl] sobre `wakelock_plus`, `screen_brightness` y el
/// modo inmersivo de Flutter. Quien compone la app solo lo elige.
class DisplayControlAndroidModule implements DependencyModule {
  const DisplayControlAndroidModule({this.backend = const PluginDisplayBackend()});

  final DisplayBackend backend;

  @override
  Future<void> register(ServiceLocator services) async =>
      services.registerSingleton<DisplayControl>(AndroidDisplayControl(backend: backend));
}
