// test/data/photographer/http_provider_repository_test.dart
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:photobooking/data/content/provider_type.dart';
import 'package:photobooking/data/http/wire.dart';
import 'package:photobooking/data/photographer/http_provider_repository.dart';
import 'package:photobooking/data/photographer/provider_repository.dart';

import '../contracts/provider_repository_contract.dart';
import '../http/mock_api.dart';

void main() {
  group('HttpProviderRepository', () {
    test('setType sends type and maps response', () async {
      final api = MockApi({
        'PUT ${ApiPaths.providerType}': (r) {
          expect(jsonDecode(r.body), {'type': 'studio'});
          return (200, {'providerType': 'studio'});
        },
      });

      final repo = HttpProviderRepository(api: api.api());
      final type = await repo.setType(ProviderChoice.studio);
      expect(type, ProviderType.studio);
      expect(api.calls, ['PUT ${ApiPaths.providerType}']);
    });

    test('setType maps errors to ProviderError', () async {
      final api = MockApi({
        'PUT ${ApiPaths.providerType}': (r) => (403, apiError('not_eligible')),
      });

      final repo = HttpProviderRepository(api: api.api());
      await expectLater(
        repo.setType(ProviderChoice.studio),
        throwsA(isA<ProviderError>().having((e) => e.code, 'code', 'not_eligible')),
      );
    });

    test('setStudioAddress sends json and maps errors', () async {
      const address = StudioAddressInput(
        line: '456 Lê Lợi',
        ward: 'Bến Nghé',
        district: 'Quận 1',
        city: 'TP.HCM',
        lat: 10.77,
        lng: 106.70,
      );

      final api = MockApi({
        'PUT ${ApiPaths.studioAddress}': (r) {
          expect(jsonDecode(r.body), address.toJson());
          return (200, address.toJson());
        },
      });

      final repo = HttpProviderRepository(api: api.api());
      await repo.setStudioAddress(address);
      expect(api.calls, ['PUT ${ApiPaths.studioAddress}']);

      api.routes['PUT ${ApiPaths.studioAddress}'] = (r) => (403, apiError('permission_denied'));
      await expectLater(
        repo.setStudioAddress(address),
        throwsA(isA<ProviderError>().having((e) => e.code, 'code', 'permission_denied')),
      );
    });

    test('myStudioAddress parses response or returns null on 404', () async {
      const addressJson = {
        'line': '456 Lê Lợi',
        'ward': 'Bến Nghé',
        'district': 'Quận 1',
        'city': 'TP.HCM',
        'lat': 10.77,
        'lng': 106.70,
      };

      final api = MockApi({
        'GET ${ApiPaths.studioAddress}': (r) => (200, addressJson),
      });

      final repo = HttpProviderRepository(api: api.api());
      final address = await repo.myStudioAddress('p1');
      expect(address, isNotNull);
      expect(address!.line, '456 Lê Lợi');
      expect(address.ward, 'Bến Nghé');
      expect(address.district, 'Quận 1');
      expect(address.city, 'TP.HCM');
      expect(address.lat, 10.77);
      expect(address.lng, 106.70);

      api.routes['GET ${ApiPaths.studioAddress}'] = (r) => (404, apiError('not_found'));
      final notFoundAddress = await repo.myStudioAddress('p1');
      expect(notFoundAddress, isNull);
    });
  });

  providerRepositoryContract('HttpProviderRepository', ({ProviderError? failWith}) async {
    Map<String, dynamic>? currentAddress;
    final api = MockApi({
      'PUT ${ApiPaths.providerType}': (r) {
        if (failWith != null) return (400, apiError(failWith.code));
        final body = jsonDecode(r.body) as Map<String, dynamic>;
        return (200, {'providerType': body['type']});
      },
      'PUT ${ApiPaths.studioAddress}': (r) {
        currentAddress = jsonDecode(r.body) as Map<String, dynamic>;
        return (200, currentAddress);
      },
      'GET ${ApiPaths.studioAddress}': (r) {
        if (currentAddress == null) return (404, apiError('not_found'));
        return (200, currentAddress);
      },
    });

    final repo = HttpProviderRepository(api: api.api());
    return (repo: repo, uid: 'p1');
  });
}
