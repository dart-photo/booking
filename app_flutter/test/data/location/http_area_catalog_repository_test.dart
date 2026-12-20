import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:photobooking/data/auth/id_token_source.dart';
import 'package:photobooking/data/http/api_client.dart';
import 'package:photobooking/data/location/fallback_areas.dart';
import 'package:photobooking/data/location/http_area_catalog_repository.dart';
import 'package:photobooking/data/location/http_place_repository.dart';
import 'package:photobooking/data/location/place_repository.dart';

Map<String, Object?> _area(String code, String name, {String? parent}) => {
  'code': code,
  'parentCode': parent,
  'level': parent == null ? 'province' : 'area',
  'name': name,
  'lat': 10.0,
  'lng': 105.0,
};

class _Server {
  var offline = false;
  var etag = 'v1';
  final requests = <http.Request>[];

  late final client = MockClient((r) async {
    requests.add(r);
    if (offline) throw http.ClientException('down');
    final path = r.url.path;
    if (path == '/v1/areas/suggest') {
      return _ok('{"items":[${_j(_area('can-tho', 'Cần Thơ'))}]}');
    }
    if (path == '/v1/areas') {
      if (r.headers['if-none-match'] == etag) {
        return http.Response('', 304, headers: {'etag': etag});
      }
      return _ok(
        '{"items":[${_j(_area('can-tho', 'Cần Thơ'))},'
        '${_j(_area('ct-ninh-kieu', 'Ninh Kiều', parent: 'can-tho'))}],'
        '"next":null}',
        {'etag': etag},
      );
    }
    if (path == '/v1/places/suggest') return http.Response('{"items":[]}', 200);
    if (path.startsWith('/v1/me/recent-places/')) return http.Response('', 204);
    return http.Response('{"code":"not_found"}', 404);
  });

  http.Response _ok(String body, [Map<String, String> headers = const {}]) =>
      http.Response.bytes(utf8.encode(body), 200, headers: headers);

  String _j(Map<String, Object?> m) =>
      '{${m.entries.map((e) => '"${e.key}":${e.value is String ? '"${e.value}"' : e.value}').join(',')}}';

  ApiClient get api => ApiClient(
    baseUrl: Uri.parse('http://api.test'),
    tokens: const StaticIdTokenSource('t'),
    client: client,
  );
}

void main() {
  late _Server server;
  late DateTime clock;
  HttpAreaCatalogRepository repo() =>
      HttpAreaCatalogRepository(server.api, now: () => clock);

  setUp(() {
    server = _Server();
    clock = DateTime.utc(2026, 12, 20);
  });

  test('suggest sends q and limit only, and caches within the TTL', () async {
    final r = repo();
    expect((await r.suggest('can tho')).single.id, 'can-tho');
    final uri = server.requests.single.url;
    expect(uri.path, '/v1/areas/suggest');
    expect(uri.queryParameters, {'q': 'can tho', 'limit': '8'});
    await r.suggest('can tho');
    expect(server.requests, hasLength(1));
    clock = clock.add(const Duration(hours: 25));
    await r.suggest('can tho');
    expect(server.requests, hasLength(2));
  });

  test(
    'a parent is sent as parent; one character never hits the API',
    () async {
      final r = repo();
      expect(await r.suggest('x'), isEmpty);
      expect(server.requests, isEmpty);
      await r.suggest('ninh', parentCode: 'can-tho');
      expect(server.requests.single.url.queryParameters.keys.toSet(), {
        'q',
        'parent',
        'limit',
      });
    },
  );

  test(
    'the catalogue is revalidated by ETag: 304 keeps, a new version replaces',
    () async {
      final r = repo();
      expect((await r.children('can-tho')).single.id, 'ct-ninh-kieu');
      clock = clock.add(const Duration(hours: 25));
      expect((await r.children('can-tho')).single.id, 'ct-ninh-kieu');
      expect(server.requests.last.headers['if-none-match'], 'v1');
      expect(server.requests, hasLength(2));
      // Within the TTL again: nothing is sent.
      await r.children('can-tho');
      expect(server.requests, hasLength(2));
      server.etag = 'v2';
      clock = clock.add(const Duration(hours: 25));
      await r.children('can-tho');
      expect(server.requests, hasLength(3));
      expect((await r.byCode('can-tho'))?.name, 'Cần Thơ');
    },
  );

  test('offline on the first load answers from the fallback areas', () async {
    server.offline = true;
    final r = repo();
    final got = await r.suggest('can tho');
    expect(got.map((a) => a.id), ['can-tho']);
    expect(got.single, fallbackAreas.firstWhere((a) => a.id == 'can-tho'));
    expect((await r.suggest('sg')).single.id, 'hcm');
    expect(await r.suggest('zzzz'), isEmpty);
  });

  test('offline after a load answers from the cached catalogue', () async {
    final r = repo();
    await r.children('can-tho');
    server.offline = true;
    final got = await r.suggest('ninh');
    expect(got.single.id, 'ct-ninh-kieu');
    expect(await r.suggest('ha noi'), isEmpty); // fallback is not mixed in
    expect((await r.byCode('ct-ninh-kieu'))?.name, 'Ninh Kiều');
  });

  test(
    'the place repository sends areaCode and geohash6, never coordinates',
    () async {
      final r = HttpPlaceRepository(server.api);
      await r.suggest(areaCode: 'hn', geohash6: 'w7er8u');
      final q = server.requests.single.url.queryParameters;
      expect(q, {'areaCode': 'hn', 'geohash6': 'w7er8u', 'limit': '10'});
      await r.touchRecent(PlaceKind.hotPlace, 'p1');
      expect(server.requests.last.method, 'PUT');
      expect(
        server.requests.last.url.path,
        '/v1/me/recent-places/hot_place/p1',
      );
    },
  );
}
