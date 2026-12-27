import 'package:flutter_test/flutter_test.dart';
import 'package:photobooking/data/map/geo.dart';
import 'package:photobooking/data/viewpoints/viewpoint.dart';
import 'package:photobooking/features/viewpoints/nav/nav_guide.dart';

import '../../../support/nav_world.dart';

/// [east] and [north] metres from the middle of the spot.
MapPoint _at(double east, double north) => navPoint(east: east, north: north);

/// A path 300 m north to the corner, then 200 m east to the viewpoint.
final _line = [_at(0, 0), _at(0, 300), _at(200, 300)];

ViewpointNavTarget _target({List<MapPoint>? line, MapPoint? at}) =>
    ViewpointNavTarget(
      PublicViewpoint(id: 'v', name: 'Đầu cầu', point: at ?? _at(200, 300)),
      path: line == null ? null : SpotPath(id: 'p', name: 'p', line: line),
    );

void main() {
  group('along a path', () {
    test('standing by it: the way to it plus the rest of it', () {
      final me = _at(20, 100);
      final g = navGuide(
        me: me,
        target: _target(line: _line),
      );
      expect(g.onPath, isTrue);
      expect(g.arrived, isFalse);
      expect(g.remainingM, closeTo(20 + 200 + 200, 1));
      // What is behind is gone: it starts beside the user.
      expect(g.ahead, hasLength(3));
      expect(distanceM(g.ahead.first, _at(0, 100)), lessThan(1));
      expect(g.ahead.skip(1), _line.skip(1));
      expect(g.approach.first, me);
      expect(g.approach.last, g.ahead.first);
    });

    test('the direction is that of the path, not of the target', () {
      final g = navGuide(
        me: _at(0, 100),
        target: _target(line: _line),
      );
      expect(g.bearingDeg, anyOf(lessThan(1), greaterThan(359)));
      final late = navGuide(
        me: _at(50, 300),
        target: _target(line: _line),
      );
      expect(late.bearingDeg, closeTo(90, 1));
    });

    test('40 m is still on it, 150 m is not and leads to it first', () {
      expect(
        navGuide(
          me: _at(-39, 100),
          target: _target(line: _line),
        ).onPath,
        isTrue,
      );
      final g = navGuide(
        me: _at(-150, 100),
        target: _target(line: _line),
      );
      expect(g.onPath, isFalse);
      expect(distanceM(g.approach.last, _at(0, 100)), lessThan(1));
      expect(g.bearingDeg, closeTo(90, 1));
      expect(g.ahead, isNotEmpty);
      expect(g.remainingM, closeTo(150 + 400, 1));
    });

    test('the target nearer than its path: straight to it', () {
      final me = _at(300, 350);
      final g = navGuide(
        me: me,
        target: _target(line: _line),
      );
      expect(g.ahead, isEmpty);
      expect(g.onPath, isFalse);
      expect(g.approach, [me, _at(200, 300)]);
      expect(g.remainingM, closeTo(111.8, 1));
    });

    test('a path that ends before the viewpoint counts the last metres', () {
      final g = navGuide(
        me: _at(0, 0),
        target: _target(line: _line, at: _at(230, 300)),
      );
      expect(g.remainingM, closeTo(530, 1));
    });

    test('a path of one point is no path', () {
      final g = navGuide(
        me: _at(0, 0),
        target: _target(line: [_at(0, 0)]),
      );
      expect(g.ahead, isEmpty);
    });
  });

  test('without a path: straight, in each of the 8 directions', () {
    const d = 500.0;
    const ways = [
      (0.0, d, 0),
      (d, d, 45),
      (d, 0.0, 90),
      (d, -d, 135),
      (0.0, -d, 180),
      (-d, -d, 225),
      (-d, 0.0, 270),
      (-d, d, 315),
    ];
    final me = _at(0, 0);
    for (final (east, north, deg) in ways) {
      final to = _at(east, north);
      final g = navGuide(
        me: me,
        target: _target(at: to),
      );
      final off = (g.bearingDeg - deg).abs();
      expect(off > 180 ? 360 - off : off, lessThan(1), reason: '$deg');
      expect(g.remainingM, closeTo(distanceM(me, to), 0.01));
      expect(g.approach, [me, to]);
      expect(g.ahead, isEmpty);
      expect(g.onPath, isFalse);
    }
  });

  group('arrived', () {
    test('within 20 m of a viewpoint', () {
      final t = _target(line: _line);
      expect(navGuide(me: _at(200, 281), target: t).arrived, isTrue);
      expect(navGuide(me: _at(200, 279), target: t).arrived, isFalse);
    });

    test('inside the radius of a spot without borders', () {
      final t = SpotNavTarget(navSpot(radiusM: 100));
      expect(navGuide(me: _at(99, 0), target: t).arrived, isTrue);
      expect(navGuide(me: _at(101, 0), target: t).arrived, isFalse);
    });

    test('inside a border, whatever the radius', () {
      final t = SpotNavTarget(
        navSpot(radiusM: 100),
        borders: [
          [_at(-30, -30), _at(30, -30), _at(30, 30), _at(-30, 30)],
          [_at(400, 0), _at(500, 0), _at(450, 90)],
        ],
      );
      expect(navGuide(me: _at(20, 20), target: t).arrived, isTrue);
      expect(navGuide(me: _at(450, 30), target: t).arrived, isTrue);
      expect(navGuide(me: _at(60, 0), target: t).arrived, isFalse);
    });

    test('a border that is no polygon does not count', () {
      final t = SpotNavTarget(
        navSpot(radiusM: 100),
        borders: [
          [_at(0, 0), _at(1, 1)],
        ],
      );
      expect(navGuide(me: _at(50, 0), target: t).arrived, isTrue);
    });
  });
}
