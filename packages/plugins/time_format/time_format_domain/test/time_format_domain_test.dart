import 'package:time_format_domain/testing.dart';

void main() {
  timeFormatRepositoryContract(
    'InMemoryTimeFormatRepository',
    create: () async => InMemoryTimeFormatRepository(),
  );
}
