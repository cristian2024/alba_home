import 'package:flutter/services.dart';
import 'package:huawei_guide_domain/huawei_guide_domain.dart';

/// [AppLaunchSettings] de Android: abre *Inicio de aplicaciones* de EMUI o, si
/// el sistema no lo deja, *Batería* o el Administrador del teléfono.
class AndroidAppLaunchSettings implements AppLaunchSettings {
  const AndroidAppLaunchSettings();

  /// Canal del plugin nativo.
  static const MethodChannel channel = MethodChannel('alba/huawei_guide');

  @override
  Future<bool> open() async {
    try {
      return await channel.invokeMethod<bool>('openAppLaunch') ?? false;
    } on MissingPluginException {
      return false;
    }
  }
}
