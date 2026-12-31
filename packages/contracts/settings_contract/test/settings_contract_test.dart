import 'package:settings_contract/settings_contract.dart';
import 'package:settings_contract/testing.dart';
import 'package:test/test.dart';

void main() {
  settingsSummaryQueryContract(
    'InMemorySettingsSummaryQuery',
    create: () async => InMemorySettingsSummaryQuery(const SettingsSummary('Español')),
    change: (SettingsSummaryQuery query) async =>
        (query as InMemorySettingsSummaryQuery).summary = const SettingsSummary('English'),
    dispose: (SettingsSummaryQuery query) => (query as InMemorySettingsSummaryQuery).close(),
  );

  test('InMemorySettingsSummaryQuery empieza con lo que se le pasa', () async {
    final InMemorySettingsSummaryQuery query = InMemorySettingsSummaryQuery(const SettingsSummary('Español'));

    expect(query.summary, const SettingsSummary('Español'));
    await query.close();
  });

  test('SettingsSummary se compara por valor', () {
    const SettingsSummary pending = SettingsSummary('Pendiente', attention: true);

    expect(pending, const SettingsSummary('Pendiente', attention: true));
    expect(pending, isNot(const SettingsSummary('Pendiente')));
    expect(pending.toString(), contains('Pendiente'));
  });
}
