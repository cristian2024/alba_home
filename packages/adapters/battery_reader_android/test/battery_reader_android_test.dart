import 'dart:async';

import 'package:battery_reader_android/battery_reader_android.dart';
import 'package:battery_reader_android/src/android_battery_reader.dart';
import 'package:battery_reader_android/src/battery_channels.dart';
import 'package:battery_reader_android/src/battery_status_mapper.dart';
import 'package:core_battery/core_battery.dart';
import 'package:core_battery/testing.dart';
import 'package:core_di/core_di.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// La parte de Kotlin simulada: responde a `current` con el último mapa y,
/// como la emisión fija de Android, manda ese mapa al escuchar y cada cambio
/// después.
class _FakeAndroid {
  _FakeAndroid() {
    final TestDefaultBinaryMessenger messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(
      const MethodChannel(BatteryChannels.methods),
      (MethodCall call) async => call.method == BatteryChannels.currentMethod ? _raw : null,
    );
    messenger.setMockStreamHandler(
      const EventChannel(BatteryChannels.status),
      MockStreamHandler.inline(
        onListen: (Object? arguments, MockStreamHandlerEventSink sink) {
          _sink = sink;
          sink.success(_raw);
        },
        onCancel: (Object? arguments) => _sink = null,
      ),
    );
  }

  Map<String, Object> _raw = <String, Object>{
    BatteryKeys.level: 64,
    BatteryKeys.status: AndroidBatteryStatus.discharging,
    BatteryKeys.plugged: 0,
    BatteryKeys.temperature: 305,
  };
  MockStreamHandlerEventSink? _sink;

  void emit(Map<String, Object> raw) {
    _raw = raw;
    _sink?.success(raw);
  }

  void set(BatteryStatus status) => emit(<String, Object>{
        BatteryKeys.level: status.level,
        BatteryKeys.status: switch (status.state) {
          BatteryChargeState.charging => AndroidBatteryStatus.charging,
          BatteryChargeState.discharging => AndroidBatteryStatus.discharging,
          BatteryChargeState.full => AndroidBatteryStatus.full,
          BatteryChargeState.notCharging => AndroidBatteryStatus.notCharging,
          BatteryChargeState.unknown => AndroidBatteryStatus.unknown,
        },
        BatteryKeys.plugged: status.isPluggedIn ? 1 : 0,
        if (status.temperatureCelsius != null) BatteryKeys.temperature: (status.temperatureCelsius! * 10).round(),
      });
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late _FakeAndroid android;

  setUp(() => android = _FakeAndroid());

  batteryReaderContract(
    'AndroidBatteryReader',
    create: AndroidBatteryReader.new,
    change: (BatteryReader reader, BatteryStatus status) async => android.set(status),
  );

  group('BatteryStatusMapper', () {
    BatteryChargeState state(int status, {required int plugged}) => BatteryStatusMapper.fromMap(
          <String, Object>{BatteryKeys.level: 50, BatteryKeys.status: status, BatteryKeys.plugged: plugged},
        ).state;

    test('pasa las décimas de grado a grados', () {
      final BatteryStatus status = BatteryStatusMapper.fromMap(
        <String, Object>{BatteryKeys.level: 22, BatteryKeys.status: AndroidBatteryStatus.charging, BatteryKeys.plugged: 2, BatteryKeys.temperature: 431},
      );

      expect(status, const BatteryStatus(level: 22, state: BatteryChargeState.charging, temperatureCelsius: 43.1));
    });

    test('sin temperatura, nivel ni estado da null, 0 y desconocido', () {
      expect(
        BatteryStatusMapper.fromMap(const <String, Object>{}),
        const BatteryStatus(level: 0, state: BatteryChargeState.unknown),
      );
    });

    test('limita el nivel a 0–100', () {
      expect(BatteryStatusMapper.fromMap(<String, Object>{BatteryKeys.level: 130}).level, 100);
    });

    test('el cargador manda sobre el estado', () {
      expect(state(AndroidBatteryStatus.notCharging, plugged: 0), BatteryChargeState.discharging);
      expect(state(AndroidBatteryStatus.full, plugged: 0), BatteryChargeState.discharging);
      expect(state(AndroidBatteryStatus.full, plugged: 1), BatteryChargeState.full);
      expect(state(AndroidBatteryStatus.discharging, plugged: 1), BatteryChargeState.notCharging);
      expect(state(AndroidBatteryStatus.notCharging, plugged: 1), BatteryChargeState.notCharging);
      expect(state(AndroidBatteryStatus.unknown, plugged: 1), BatteryChargeState.unknown);
    });
  });

  test('varios oyentes a la vez reciben todos los cambios', () async {
    const AndroidBatteryReader reader = AndroidBatteryReader();
    final List<BatteryStatus> first = <BatteryStatus>[];
    final List<BatteryStatus> second = <BatteryStatus>[];
    final StreamSubscription<BatteryStatus> a = reader.watchStatus().listen(first.add);
    await pumpEventQueue();
    final StreamSubscription<BatteryStatus> b = reader.watchStatus().listen(second.add);
    await pumpEventQueue();

    android.set(const BatteryStatus(level: 70, state: BatteryChargeState.charging, temperatureCelsius: 30));
    await pumpEventQueue();

    expect(first.map((BatteryStatus status) => status.level), <int>[64, 70]);
    expect(second.map((BatteryStatus status) => status.level), <int>[64, 70]);

    await a.cancel();
    android.set(const BatteryStatus(level: 75, state: BatteryChargeState.charging, temperatureCelsius: 30));
    await pumpEventQueue();
    expect(second.last.level, 75);
    await b.cancel();
  });

  test('si la lectura actual falla, watchStatus lo avisa y sigue con los cambios', () async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel(BatteryChannels.methods),
      (MethodCall call) async => throw PlatformException(code: 'sin_bateria'),
    );
    final List<Object> errors = <Object>[];
    final List<int> levels = <int>[];
    final StreamSubscription<BatteryStatus> subscription = const AndroidBatteryReader()
        .watchStatus()
        .listen((BatteryStatus status) => levels.add(status.level), onError: errors.add);
    await pumpEventQueue();

    android.set(const BatteryStatus(level: 70, state: BatteryChargeState.charging, temperatureCelsius: 30));
    await pumpEventQueue();

    expect(errors.single, isA<PlatformException>());
    expect(levels.last, 70);
    await subscription.cancel();
  });

  test('current sin respuesta de Android da una lectura desconocida', () async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(const MethodChannel(BatteryChannels.methods), (MethodCall call) async => null);

    expect(await const AndroidBatteryReader().current(), const BatteryStatus(level: 0, state: BatteryChargeState.unknown));
  });

  test('BatteryReaderModule registra el lector de Android', () async {
    final ServiceLocator services = ServiceLocator();
    await const BatteryReaderModule().register(services);

    expect(services.get<BatteryReader>(), isA<AndroidBatteryReader>());
    await services.reset();
  });
}
