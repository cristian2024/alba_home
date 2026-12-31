import 'package:core_di/core_di.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:huawei_guide_android/huawei_guide_android.dart';
import 'package:huawei_guide_domain/huawei_guide_domain.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  void answer(Object? Function(MethodCall call)? handler) =>
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
        AndroidAppLaunchSettings.channel,
        handler == null ? null : (MethodCall call) async => handler(call),
      );

  tearDown(() => answer(null));

  test('pide al plugin nativo abrir «Inicio de aplicaciones»', () async {
    final List<String> calls = <String>[];
    answer((MethodCall call) {
      calls.add(call.method);
      return true;
    });

    expect(await const AndroidAppLaunchSettings().open(), isTrue);
    expect(calls, <String>['openAppLaunch']);
  });

  test('devuelve false si el teléfono no tiene la pantalla', () async {
    answer((MethodCall call) => false);
    expect(await const AndroidAppLaunchSettings().open(), isFalse);

    answer((MethodCall call) => null);
    expect(await const AndroidAppLaunchSettings().open(), isFalse);
  });

  test('sin plugin nativo (fuera de Android) devuelve false', () async {
    expect(await const AndroidAppLaunchSettings().open(), isFalse);
  });

  test('el módulo registra la pantalla de EMUI', () async {
    final ServiceLocator services = ServiceLocator();
    await const HuaweiGuideAndroidModule().register(services);

    expect(services.get<AppLaunchSettings>(), isA<AndroidAppLaunchSettings>());
    await services.reset();
  });
}
