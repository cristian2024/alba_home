import 'dart:async';

import 'package:test/test.dart';
import 'package:time_format/time_format.dart';

void main() {
  const TimeFormatter hours24 = TimeFormatter.hours24;
  const TimeFormatter hours12 = TimeFormatter(
    format: TimeFormat.hours12,
    am: 'a. m.',
    pm: 'p. m.',
  );

  test('con 24 horas, sin periodo y con cero delante solo si se pide', () {
    expect(hours24.time(6, 5), const TimeText('6:05'));
    expect(hours24.time(6, 5, padded: true), const TimeText('06:05'));
    expect(hours24.text(18, 30), '18:30');
    expect(hours24.text(0, 0), '0:00');
    expect(hours24.periodOf(18), isNull);
  });

  test('con 12 horas, nunca lleva cero delante', () {
    expect(hours12.time(6, 5, padded: true), const TimeText('6:05', 'a. m.'));
    expect(hours12.text(18, 30), '6:30\u00A0p. m.');
  });

  test('la medianoche es 12 a. m. y el mediodía, 12 p. m.', () {
    expect(hours12.text(0, 0), '12:00\u00A0a. m.');
    expect(hours12.text(11, 59), '11:59\u00A0a. m.');
    expect(hours12.text(12, 0), '12:00\u00A0p. m.');
    expect(hours12.text(23, 59), '11:59\u00A0p. m.');
  });

  test('la una va en singular, también por la tarde con 12 horas', () {
    expect(hours24.isSingular(1), isTrue);
    expect(hours24.isSingular(13), isFalse);
    expect(hours12.isSingular(13), isTrue);
    expect(hours12.isSingular(12), isFalse);
  });

  test('otherHalf pasa a la otra mitad del día', () {
    expect(TimeFormatter.otherHalf(6), 18);
    expect(TimeFormatter.otherHalf(18), 6);
    expect(TimeFormatter.otherHalf(0), 12);
  });

  test('split separa lo que escribió text y deja igual lo demás', () {
    for (int hour = 0; hour < Duration.hoursPerDay; hour++) {
      expect(hours12.split(hours12.text(hour, 7)), hours12.time(hour, 7));
      expect(hours24.split(hours24.text(hour, 7)), hours24.time(hour, 7));
    }
    expect(hours12.split('18 %'), const TimeText('18 %'));
  });

  test('el coordinador avisa solo cuando cambia', () async {
    final TimeFormatCoordinator coordinator = TimeFormatCoordinator();
    final List<TimeFormatter> changes = <TimeFormatter>[];
    final StreamSubscription<TimeFormatter> subscription = coordinator.changes
        .listen(changes.add);
    expect(coordinator.formatter, hours24);

    coordinator
      ..formatter = hours24
      ..formatter = hours12
      ..formatter = hours12;

    expect(coordinator.formatter, hours12);
    expect(changes, <TimeFormatter>[hours12]);
    await subscription.cancel();
  });

  test('se leen en los fallos de los tests', () {
    expect('${const TimeText('6:30', 'a. m.')}', contains('6:30'));
    expect('$hours12', contains('hours12'));
    expect(TimeFormatCoordinator.instance.formatter, hours24);
  });
}
