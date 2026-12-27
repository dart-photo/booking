// test/data/spot_walks/http_consent_repository_test.dart
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:photobooking/data/http/api_client.dart';
import 'package:photobooking/data/spot_walks/http_consent_repository.dart';

import '../http/mock_api.dart';

void main() {
  for (final granted in [true, false]) {
    test(
      'puts the decision, granted: $granted, with its time in UTC',
      () async {
        final mock = MockApi({
          'PUT /v1/me/consents/spot-walks': (r) => (200, jsonDecode(r.body)),
        });
        await HttpConsentRepository(mock.api()).put(
          granted: granted,
          version: '2026-12-27',
          decidedAt: DateTime.parse('2026-12-27T10:00:00+07:00').toLocal(),
        );
        expect(jsonDecode(mock.requests.single.body), {
          'granted': granted,
          'version': '2026-12-27',
          'decidedAt': '2026-12-27T03:00:00.000Z',
        });
      },
    );
  }

  test('a refusal keeps the code of the server', () async {
    final mock = MockApi({
      'PUT /v1/me/consents/spot-walks': (_) =>
          (400, apiError('invalid_argument')),
    });
    await expectLater(
      HttpConsentRepository(mock.api())
          .put(granted: true, version: 'v', decidedAt: DateTime.utc(2026)),
      throwsA(
        isA<ApiException>().having((e) => e.code, 'code', 'invalid_argument'),
      ),
    );
  });
}
