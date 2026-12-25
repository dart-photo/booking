// lib/features/spots/spot_shape_scene.dart
import 'package:flutter/painting.dart';
import 'package:photobooking/data/map/geo.dart';
import 'package:photobooking/data/map/map_scene.dart';
import 'package:photobooking/data/viewpoints/viewpoint.dart';

/// How far around a single point a shape map looks.
const double _pointFrameM = 150;

/// The borders of a spot (be#175) as unnamed areas, `border:<spotId>:<i>`. A
/// ring that cannot be a polygon is left out.
List<SceneArea> borderAreas(
  String spotId,
  List<List<MapPoint>> borders,
  Color color,
) => [
  for (final (i, ring) in borders.indexed)
    if (ring.length >= 3)
      SceneArea(id: 'border:$spotId:$i', name: '', color: color, ring: ring),
];

/// The height of a building nobody measured: low enough to see over.
const double kUnknownBlockHeightM = 6;

/// The buildings of a spot (be#181) as blocks, `arch:<spotId>:<i>`. A ring
/// that cannot be a polygon is left out.
List<SceneBlock> architectureBlocks(
  String spotId,
  List<List<MapPoint>> rings,
  Color color,
) => [
  for (final (i, ring) in rings.indexed)
    if (ring.length >= 3)
      SceneBlock(
        id: 'arch:$spotId:$i',
        ring: ring,
        color: color,
        heightM: kUnknownBlockHeightM,
      ),
];

/// The walking paths of a spot as dashed lines (a border is a solid one),
/// `path:<id>`.
List<SceneLine> pathLines(List<SpotPath> paths, Color color) => [
  for (final p in paths)
    if (p.line.length >= 2)
      SceneLine(id: 'path:${p.id}', points: p.line, color: color, dashed: true),
];

/// The box of everything [data] draws: borders, paths and viewpoints. Null
/// when there is nothing.
GeoBounds? shapeBounds(SpotViewpoints data) => boundsOfPoints([
  for (final ring in data.borders) ...ring,
  for (final p in data.layout.paths) ...p.line,
  for (final v in data.viewpoints) v.point,
]);

/// The box of [points], opened up around a single place; null for none.
GeoBounds? boundsOfPoints(List<MapPoint> points) {
  if (points.isEmpty) return null;
  final b = GeoBounds.of(points);
  return b.south == b.north && b.west == b.east
      ? GeoBounds.around(points.first, _pointFrameM)
      : b;
}
