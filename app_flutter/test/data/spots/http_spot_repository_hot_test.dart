// test/data/spots/http_spot_repository_hot_test.dart
import 'package:flutter_test/flutter_test.dart';
import 'package:photobooking/data/spots/http_spot_repository.dart';

import '../content/http_spot_discovery_test.dart' show wireEntry;
import '../http/mock_api.dart';

void main() {
  test('hot sends exactly key and geohash6: no personal flag, no coordinates', () async {
    final api = MockApi({
      'GET /v1/spots/hot': (r) => (
        200,
        {
          'key': 'hcm',
          'rankedAt': '2026-12-02T00:00:00.000Z',
          'algorithm': 'rules-v1',
          'entries': [wireEntry('a')],
        },
      ),
    });
    final repo = HttpSpotRepository(api.api());
    await repo.hot('hcm', geohash6: 'w3gvk1');
    expect(api.requests.single.url.queryParameters, {
      'key': 'hcm',
      'geohash6': 'w3gvk1',
    });
    final q = api.requests.single.url.query;
    expect(q, isNot(contains('lat')));
    expect(q, isNot(contains('lng')));
    expect(q, isNot(contains('personal')));
  });

  test('without a geohash6 the query is only key', () async {
    final api = MockApi({
      'GET /v1/spots/hot': (r) => (
        200,
        {'key': 'hcm', 'rankedAt': '2026-12-02T00:00:00.000Z', 'entries': [wireEntry('a')]},
      ),
    });
    await HttpSpotRepository(api.api()).hot('hcm');
    expect(api.requests.single.url.queryParameters, {'key': 'hcm'});
  });

  test('the fall back to all keeps the geohash6; the response algorithm is reported', () async {
    final seen = <String?>[];
    final api = MockApi({
      'GET /v1/spots/hot': (r) {
        final key = r.url.queryParameters['key'];
        return (
          200,
          {
            'key': key,
            'rankedAt': '2026-12-02T00:00:00.000Z',
            if (key == 'all') 'algorithm': 'rules-v1',
            'entries': key == 'hue' ? <Object>[] : [wireEntry('a')],
          },
        );
      },
    });
    final repo = HttpSpotRepository(api.api(), onHotList: seen.add);
    await repo.hot('hue', geohash6: 'w7cx5k');
    expect(api.requests.map((r) => r.url.queryParameters), [
      {'key': 'hue', 'geohash6': 'w7cx5k'},
      {'key': 'all', 'geohash6': 'w7cx5k'},
    ]);
    // Only the list that was shown is reported, with its algorithm.
    expect(seen, ['rules-v1']);
  });

  test('a plain list reports no algorithm', () async {
    final seen = <String?>[];
    final api = MockApi({
      'GET /v1/spots/hot': (r) => (
        200,
        {'key': 'all', 'rankedAt': '2026-12-02T00:00:00.000Z', 'entries': [wireEntry('a')]},
      ),
    });
    await HttpSpotRepository(api.api(), onHotList: seen.add).hot('all');
    expect(seen, [null]);
  });
}
