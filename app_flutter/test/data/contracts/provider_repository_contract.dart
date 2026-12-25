// test/data/contracts/provider_repository_contract.dart
import 'package:flutter_test/flutter_test.dart';
import 'package:photobooking/data/content/provider_type.dart';
import 'package:photobooking/data/photographer/provider_repository.dart';

void providerRepositoryContract(
  String label,
  Future<({ProviderRepository repo, String uid})> Function({
    ProviderError? failWith,
  }) create,
) {
  group('$label ProviderRepository contract', () {
    test('setType sets individual and studio', () async {
      final h = await create();
      final t1 = await h.repo.setType(ProviderChoice.studio);
      expect(t1, ProviderType.studio);

      final t2 = await h.repo.setType(ProviderChoice.individual);
      expect(t2, ProviderType.individual);
    });

    test('setType maps not_eligible', () async {
      final h = await create(failWith: const ProviderError('not_eligible'));
      await expectLater(
        h.repo.setType(ProviderChoice.studio),
        throwsA(
          isA<ProviderError>().having((e) => e.code, 'code', 'not_eligible'),
        ),
      );
    });

    test('setStudioAddress and myStudioAddress round trip', () async {
      final h = await create();
      expect(await h.repo.myStudioAddress(h.uid), isNull);

      const address = StudioAddressInput(
        line: '123 Đường Số 1',
        district: 'Quận 1',
        city: 'TP.HCM',
      );
      await h.repo.setStudioAddress(address);
      final readBack = await h.repo.myStudioAddress(h.uid);
      expect(readBack, isNotNull);
      expect(readBack!.line, address.line);
      expect(readBack.district, address.district);
      expect(readBack.city, address.city);
    });
  });
}
