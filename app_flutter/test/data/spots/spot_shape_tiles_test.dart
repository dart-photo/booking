// test/data/spots/spot_shape_tiles_test.dart
import 'package:flutter_test/flutter_test.dart';
import 'package:photobooking/data/map/geo.dart';
import 'package:photobooking/data/spots/spot_shape_tiles.dart';

const _quan1 = MapPoint(lat: 10.7769, lng: 106.7009);

void main() {
  test('a 1 km box in Quận 1 is 1 to 4 tiles, the centre one among them', () {
    final tiles = shapeTiles(GeoBounds.around(_quan1, 500));
    expect(tiles.length, inInclusiveRange(1, 4));
    // floor((106.7009 + 180) / 360 * 2^14), and the Mercator row.
    expect(tiles, contains((x: 13048, y: 7698)));
    expect(tiles.toSet(), hasLength(tiles.length));
  });

  test('a point is its own tile', () {
    expect(shapeTiles(GeoBounds.of(const [_quan1])), [(x: 13048, y: 7698)]);
  });

  test('a large box gets the 9 tiles around its centre, never more', () {
    final tiles = shapeTiles(GeoBounds.around(_quan1, 50000));
    expect(tiles, hasLength(9));
    expect(tiles[4], (x: 13048, y: 7698));
    expect(tiles.map((t) => t.x).toSet(), {13047, 13048, 13049});
    expect(tiles.map((t) => t.y).toSet(), {7697, 7698, 7699});
  });

  test('the edges of the world stay inside the grid', () {
    const world = GeoBounds(west: -180, south: -90, east: 180, north: 90);
    const corner = GeoBounds(west: 179.99, south: -90, east: 180, north: -89);
    for (final b in [world, corner]) {
      for (final t in shapeTiles(b)) {
        expect(t.x, inInclusiveRange(0, 16383));
        expect(t.y, inInclusiveRange(0, 16383));
      }
    }
  });
}
