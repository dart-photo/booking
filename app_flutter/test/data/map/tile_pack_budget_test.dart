import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:photobooking/data/map/geo.dart';
import 'package:photobooking/data/map/tile_packs.dart';

const _mb = 1024 * 1024;

TilePack _pack(String id, int day, {int mb = 40}) => TilePack(
  spotId: id,
  regionId: day,
  estBytes: mb * _mb,
  lastUsed: DateTime.utc(2026, 12, day),
  complete: true,
);

/// Slippy-map x/y of a point at zoom [z], written out here on purpose.
({int x, int y}) _tile(double lat, double lng, int z) {
  final n = math.pow(2, z).toDouble();
  final x = ((lng + 180) / 360 * n).floor();
  final r = lat * math.pi / 180;
  final y = ((1 - math.log(math.tan(r) + 1 / math.cos(r)) / math.pi) / 2 * n)
      .floor();
  return (x: x, y: y);
}

void main() {
  // Bà Nà Hills, a box of 1 km on every side.
  final box = GeoBounds.around(
    const MapPoint(lat: 15.9979, lng: 107.9877),
    500,
  );

  test('tilesIn counts the tiles of the box over every zoom', () {
    var want = 0;
    for (var z = 12; z <= 17; z++) {
      final a = _tile(box.north, box.west, z);
      final b = _tile(box.south, box.east, z);
      want += (b.x - a.x + 1) * (b.y - a.y + 1);
    }
    expect(tilesIn(box, minZoom: 12, maxZoom: 17), want);
    // z12 is one tile, z17 a handful: a 1 km box stays tiny.
    expect(want, inInclusiveRange(6, 60));
  });

  test('estimatePackBytes is the tile count times 40 KB', () {
    expect(
      estimatePackBytes(box),
      tilesIn(box, minZoom: 12, maxZoom: 17) * 40 * 1024,
    );
  });

  test('evicts the least recently opened packs above the budget', () {
    final packs = [_pack('c', 3), _pack('a', 1), _pack('d', 4), _pack('b', 2)];
    final out = packsToEvict(
      packs,
      keepSpotId: 'new',
      incomingBytes: 40 * _mb,
      budget: 150 * _mb,
    );
    // 4 x 40 + 40 = 200 MB: two go to reach 120 MB, oldest first.
    expect(out.map((p) => p.spotId), ['a', 'b']);
    final three = packsToEvict(
      packs.take(3).toList(),
      keepSpotId: 'new',
      incomingBytes: 40 * _mb,
      budget: 150 * _mb,
    );
    expect(three.map((p) => p.spotId), ['a']);
  });

  test('never evicts the pack being opened', () {
    final out = packsToEvict(
      [_pack('keep', 1, mb: 100), _pack('b', 2, mb: 100)],
      keepSpotId: 'keep',
      incomingBytes: 0,
      budget: 150 * _mb,
    );
    expect(out.map((p) => p.spotId), ['b']);
  });

  test('no eviction under budget', () {
    expect(
      packsToEvict(
        [_pack('a', 1), _pack('b', 2)],
        keepSpotId: 'x',
        incomingBytes: 40 * _mb,
      ),
      isEmpty,
    );
  });

  test('the pack budget leaves the ambient cache its share of 200 MB', () {
    expect(kPackBudgetBytes + kAmbientCacheBytes, kTileBudgetBytes);
  });
}
