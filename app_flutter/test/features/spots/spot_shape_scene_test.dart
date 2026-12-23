// test/features/spots/spot_shape_scene_test.dart
import 'dart:ui' show Color;

import 'package:flutter_test/flutter_test.dart';
import 'package:photobooking/data/map/geo.dart';
import 'package:photobooking/data/viewpoints/viewpoint.dart';
import 'package:photobooking/features/spots/spot_shape_scene.dart';

import '../../support/viewpoints_world.dart';

const _c = Color(0xFF123456);
const _a = MapPoint(lat: 10, lng: 106);
const _b = MapPoint(lat: 10.001, lng: 106.001);

void main() {
  test('borderAreas: one unnamed area per ring, a broken ring is left out', () {
    final areas = borderAreas('s9', [
      ViewpointsWorld.borders[0],
      const [_a, _b],
      ViewpointsWorld.borders[1],
    ], _c);
    expect(areas.map((a) => a.id), ['border:s9:0', 'border:s9:2']);
    expect(areas.every((a) => a.name.isEmpty && a.color == _c), isTrue);
    expect(areas.first.ring, ViewpointsWorld.borders[0]);
  });

  test('pathLines: a dashed line per path, one with a single point is left '
      'out', () {
    final lines = pathLines(const [
      SpotPath(id: 'p1', name: 'Lối A', line: [_a, _b]),
      SpotPath(id: 'p2', name: 'Lối B', line: [_a]),
    ], _c);
    expect(lines.single.id, 'path:p1');
    expect(lines.single.points, [_a, _b]);
    expect(lines.single.dashed, isTrue);
  });

  test('shapeBounds holds borders, paths and viewpoints; null for nothing', () {
    final data = ViewpointsWorld.withBorders(ViewpointsWorld.baNa());
    final b = shapeBounds(data)!;
    for (final p in [
      for (final r in data.borders) ...r,
      for (final p in data.layout.paths) ...p.line,
      for (final v in data.viewpoints) v.point,
    ]) {
      expect(b.contains(p), isTrue, reason: '$p');
    }
    expect(shapeBounds(ViewpointsWorld.bare()), isNull);
  });

  test('a single place opens a frame around it', () {
    final b = boundsOfPoints(const [_a])!;
    expect(b.north, greaterThan(b.south));
    expect(b.center.lat, closeTo(_a.lat, 1e-9));
  });

  test('hasShape', () {
    expect(ViewpointsWorld.bare().hasShape, isFalse);
    expect(
      ViewpointsWorld.withBorders(ViewpointsWorld.bare()).hasShape,
      isTrue,
    );
  });
}
