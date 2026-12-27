// lib/data/map/geo.dart
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:photobooking/core/geo.dart' show haversineKm;

/// A place on the map, in degrees.
@immutable
class MapPoint {
  const MapPoint({required this.lat, required this.lng});

  final double lat;
  final double lng;

  @override
  bool operator ==(Object other) =>
      other is MapPoint && other.lat == lat && other.lng == lng;

  @override
  int get hashCode => Object.hash(lat, lng);

  @override
  String toString() => 'MapPoint($lat,$lng)';
}

/// Metres between two points on the sphere ([haversineKm] x 1000).
double distanceM(MapPoint a, MapPoint b) =>
    haversineKm(a.lat, a.lng, b.lat, b.lng) * 1000;

/// The circle of [radiusM] metres around [center] as an open ring of 64
/// points.
List<MapPoint> circleRing(MapPoint center, double radiusM) {
  final dLat = radiusM / GeoBounds.metersPerDegree;
  final cos = math.max(math.cos(center.lat * math.pi / 180), 0.01);
  return [
    for (var i = 0; i < 64; i++)
      MapPoint(
        lat: center.lat + dLat * math.sin(2 * math.pi * i / 64),
        lng: center.lng + dLat / cos * math.cos(2 * math.pi * i / 64),
      ),
  ];
}

/// A map box in degrees, sent as `bbox=west,south,east,north`.
@immutable
class GeoBounds {
  const GeoBounds({
    required this.west,
    required this.south,
    required this.east,
    required this.north,
  });

  /// The box of [radiusM] metres around [center] on every side.
  factory GeoBounds.around(MapPoint center, double radiusM) =>
      _grow(center, center, radiusM);

  /// The smallest box holding every one of [points] (at least one).
  factory GeoBounds.of(Iterable<MapPoint> points) {
    final it = points.iterator;
    if (!it.moveNext()) throw ArgumentError('points must not be empty');
    var south = it.current.lat, north = south;
    var west = it.current.lng, east = west;
    while (it.moveNext()) {
      final p = it.current;
      south = math.min(south, p.lat);
      north = math.max(north, p.lat);
      west = math.min(west, p.lng);
      east = math.max(east, p.lng);
    }
    return GeoBounds(west: west, south: south, east: east, north: north);
  }

  final double west;
  final double south;
  final double east;
  final double north;

  /// Metres in one degree of latitude on the sphere [haversineKm] uses.
  static const metersPerDegree = 111194.926644559;

  static GeoBounds _grow(MapPoint sw, MapPoint ne, double meters) {
    final dLat = meters / metersPerDegree;
    final midLat = (sw.lat + ne.lat) / 2;
    final cos = math.max(math.cos(midLat * math.pi / 180), 0.01);
    final dLng = dLat / cos;
    return GeoBounds(
      west: sw.lng - dLng,
      south: sw.lat - dLat,
      east: ne.lng + dLng,
      north: ne.lat + dLat,
    );
  }

  /// This box grown by [meters] on every side.
  GeoBounds padded(double meters) => _grow(
    MapPoint(lat: south, lng: west),
    MapPoint(lat: north, lng: east),
    meters,
  );

  MapPoint get center =>
      MapPoint(lat: (south + north) / 2, lng: (west + east) / 2);

  bool contains(MapPoint p) =>
      p.lat >= south && p.lat <= north && p.lng >= west && p.lng <= east;

  @override
  bool operator ==(Object other) =>
      other is GeoBounds &&
      other.west == west &&
      other.south == south &&
      other.east == east &&
      other.north == north;

  @override
  int get hashCode => Object.hash(west, south, east, north);

  @override
  String toString() => 'GeoBounds($west,$south,$east,$north)';
}
