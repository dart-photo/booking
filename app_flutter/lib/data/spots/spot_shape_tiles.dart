// lib/data/spots/spot_shape_tiles.dart
import 'dart:math' as math;

import 'package:photobooking/data/map/geo.dart';

/// A Web Mercator tile at zoom [spotShapeZoom].
typedef ShapeTile = ({int x, int y});

/// The only zoom the API serves spot shapes at, and the lowest one the map
/// draws them at (be#175).
const spotShapeZoom = 14;

/// The furthest latitude of the Web Mercator square.
const _maxLat = 85.0511287798;

/// The tiles covering [b], at most 9: a larger box gets only the 3 x 3 around
/// its centre.
List<ShapeTile> shapeTiles(GeoBounds b) {
  final centre = _tileOf(b.center);
  final topLeft = _tileOf(MapPoint(lat: b.north, lng: b.west));
  final bottomRight = _tileOf(MapPoint(lat: b.south, lng: b.east));
  return [
    for (
      var y = math.max(topLeft.y, centre.y - 1);
      y <= math.min(bottomRight.y, centre.y + 1);
      y++
    )
      for (
        var x = math.max(topLeft.x, centre.x - 1);
        x <= math.min(bottomRight.x, centre.x + 1);
        x++
      )
        (x: x, y: y),
  ];
}

ShapeTile _tileOf(MapPoint p) {
  const n = 1 << spotShapeZoom;
  final lat = p.lat.clamp(-_maxLat, _maxLat) * math.pi / 180;
  final x = (p.lng + 180) / 360 * n;
  final y = (1 - math.log(math.tan(lat) + 1 / math.cos(lat)) / math.pi) / 2 * n;
  return (x: x.floor().clamp(0, n - 1), y: y.floor().clamp(0, n - 1));
}
