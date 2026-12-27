// test/data/spots/http_spot_repository_shapes_test.dart
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:photobooking/data/map/geo.dart';
import 'package:photobooking/data/spots/http_spot_repository.dart';
import 'package:photobooking/data/spots/spot_providers.dart';
import 'package:photobooking/data/spots/spot_repository.dart';

import '../../support/fake_spot_repository.dart';
import '../http/contract_schema.dart';
import '../http/mock_api.dart';

Map<String, Object> _p(double lat, double lng) => {'lat': lat, 'lng': lng};

final _tile = {
  'z': 14,
  'x': 13048,
  'y': 7699,
  'items': [
    {
      'spotId': 's1',
      'name': 'Nhà thờ Đức Bà',
      'point': _p(10.7798, 106.699),
      'borders': [
        [_p(10.7795, 106.6985), _p(10.7795, 106.6995), _p(10.78, 106.699)],
        [_p(10.7801, 106.6985), _p(10.7801, 106.6995), _p(10.7805, 106.699)],
      ],
      'architectureBorders': <Object>[],
      'walkingPaths': [
        {
          'id': 'w1',
          'name': 'Lối vào',
          'line': [_p(10.779, 106.698), _p(10.7795, 106.6985)],
        },
      ],
    },
  ],
};

void main() {
  test('the sample matches the contract', () {
    golden(_tile, 'SpotShapeTile');
  });

  test('shapesInTile asks for the zoom 14 tile and reads every border and '
      'path', () async {
    final api = MockApi({
      'GET /v1/public/spots/shapes/14/13048/7699': (r) => (200, _tile),
    });
    final shapes = await HttpSpotRepository(api.api())
        .shapesInTile(13048, 7699);
    expect(api.requests.single.url.query, isEmpty);
    final s = shapes.single;
    expect((s.spotId, s.name), ('s1', 'Nhà thờ Đức Bà'));
    expect(s.point, const MapPoint(lat: 10.7798, lng: 106.699));
    expect(s.borders, hasLength(2));
    expect(s.paths.single.name, 'Lối vào');
    expect(s.paths.single.line, hasLength(2));
  });

  test('a refused tile is a SpotError', () async {
    final api = MockApi({
      'GET /v1/public/spots/shapes/14/1/1': (r) => (
        400,
        {
          'error': {'code': 'invalid_argument', 'message': 'x'},
        },
      ),
    });
    await expectLater(
      HttpSpotRepository(api.api()).shapesInTile(1, 1),
      throwsA(isA<SpotError>()),
    );
  });

  group('spotShapeTileProvider', () {
    test('a tile is asked for once while it is kept', () async {
      final repo = FakeSpotRepository();
      final c = ProviderContainer.test(
        overrides: [spotRepositoryProvider.overrideWithValue(repo)],
      );
      await c.read(spotShapeTileProvider((x: 1, y: 2)).future);
      await c.pump();
      await c.read(spotShapeTileProvider((x: 1, y: 2)).future);
      expect(repo.shapeTileCalls, [(x: 1, y: 2)]);
    });

    test('a failed tile is asked for again', () async {
      final repo = FakeSpotRepository()
        ..shapesOf = (_) => throw const SpotError(SpotErrorCode.network);
      final c = ProviderContainer.test(
        overrides: [spotRepositoryProvider.overrideWithValue(repo)],
      );
      await expectLater(
        c.read(spotShapeTileProvider((x: 1, y: 2)).future),
        throwsA(isA<SpotError>()),
      );
      await c.pump();
      repo.shapesOf = (_) => const [];
      expect(await c.read(spotShapeTileProvider((x: 1, y: 2)).future), isEmpty);
      expect(repo.shapeTileCalls, hasLength(2));
    });
  });
}
