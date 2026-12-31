import 'package:async/async.dart';
import 'package:test/test.dart';

import '../settings_summary.dart';
import '../settings_summary_query.dart';

/// Tests de contrato de [SettingsSummaryQuery]. Toda implementación debe
/// pasarlos.
///
/// - [create] devuelve una consulta en su estado inicial.
/// - [change] cambia lo que la sección resume, para que el resumen cambie.
/// - [dispose], si se da, la libera al terminar.
void settingsSummaryQueryContract(
  String implementation, {
  required Future<SettingsSummaryQuery> Function() create,
  required Future<void> Function(SettingsSummaryQuery query) change,
  Future<void> Function(SettingsSummaryQuery query)? dispose,
}) {
  group('SettingsSummaryQuery ($implementation)', () {
    late SettingsSummaryQuery query;

    setUp(() async => query = await create());
    tearDown(() async => dispose?.call(query));

    test('emite el resumen al suscribirse', () async {
      expect((await query.watchSettingsSummary().first).text, isNotEmpty);
    });

    test('emite un resumen nuevo cuando cambia la sección', () async {
      final StreamQueue<SettingsSummary> summaries = StreamQueue<SettingsSummary>(query.watchSettingsSummary());
      final SettingsSummary first = await summaries.next;

      await change(query);
      await expectLater(summaries, emitsThrough(isNot(first)));
      await summaries.cancel();
    });

    test('un suscriptor nuevo recibe el resumen actual', () async {
      final SettingsSummary before = await query.watchSettingsSummary().first;
      await change(query);

      expect(await query.watchSettingsSummary().first, isNot(before));
    });
  });
}
