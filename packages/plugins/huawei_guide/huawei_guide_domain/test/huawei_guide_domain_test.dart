import 'package:huawei_guide_domain/testing.dart';
import 'package:test/test.dart';

void main() {
  huaweiGuideRepositoryContract(
    'InMemoryHuaweiGuideRepository',
    create: () async => InMemoryHuaweiGuideRepository(),
  );

  test('InMemoryHuaweiGuideRepository empieza con lo que se le pasa', () async {
    expect(await InMemoryHuaweiGuideRepository(done: true).isDone(), isTrue);
  });

  test('InMemoryAppLaunchSettings cuenta las aperturas y devuelve lo pedido', () async {
    final InMemoryAppLaunchSettings settings = InMemoryAppLaunchSettings(opens: false);

    expect(await settings.open(), isFalse);
    settings.opens = true;
    expect(await settings.open(), isTrue);
    expect(settings.openCount, 2);
  });
}
