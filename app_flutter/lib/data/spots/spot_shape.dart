// lib/data/spots/spot_shape.dart
import 'package:flutter/foundation.dart';
import 'package:photobooking/data/map/geo.dart';
import 'package:photobooking/data/viewpoints/viewpoint.dart' show SpotPath;

/// What a map draws of a spot (be#175): its borders, the main one first, as
/// open rings, and its walking paths. It has at least one of them.
@immutable
class SpotShape {
  const SpotShape({
    required this.spotId,
    required this.name,
    required this.point,
    required this.borders,
    required this.paths,
  });

  final String spotId;
  final String name;
  final MapPoint point;
  final List<List<MapPoint>> borders;
  final List<SpotPath> paths;

  @override
  bool operator ==(Object other) =>
      other is SpotShape &&
      other.spotId == spotId &&
      other.name == name &&
      other.point == point &&
      other.borders.length == borders.length &&
      [for (final (i, r) in borders.indexed) listEquals(other.borders[i], r)]
          .every((same) => same) &&
      listEquals(other.paths, paths);

  @override
  int get hashCode => Object.hash(
    spotId,
    name,
    point,
    Object.hashAll([for (final r in borders) Object.hashAll(r)]),
    Object.hashAll(paths),
  );
}
