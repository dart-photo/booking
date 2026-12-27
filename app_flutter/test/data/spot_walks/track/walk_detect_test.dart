// test/data/spot_walks/track/walk_detect_test.dart
import 'package:flutter_test/flutter_test.dart';
import 'package:photobooking/data/map/geo.dart';
import 'package:photobooking/data/spot_walks/track/walk_detect.dart';
import 'package:photobooking/data/spot_walks/track/walk_track.dart';

import 'walk_path.dart';

void main() {
  /// The time in the session of the points of a part.
  Iterable<int> times(WalkTrack part) {
    final from = part.startedAt.difference(walkStart).inMilliseconds;
    return part.points.map((p) => from + p.t);
  }

  group('walkingSegments', () {
    test('a ride before the walk is left out whole', () {
      final path = PathBuilder(metres(-5000, 0))..walk(origin, kmh: 30);
      final arrived = path.t;
      path.loop(540); // 8 minutes
      final parts = walkingSegments(path.build());
      expect(parts, hasLength(1));
      expect(times(parts.single).every((t) => t > arrived), isTrue);
      expect(parts.single.lengthM, greaterThan(500));
      expect(parts.single.points.first.t, 0);
      expect(parts.single.breaks, isEmpty);
    });

    test('a ride after the walk is left out too', () {
      final path = PathBuilder(origin)..loop(540);
      final left = path.t;
      path.walk(metres(3000, 0), kmh: 30);
      final parts = walkingSegments(path.build());
      expect(parts, hasLength(1));
      expect(times(parts.single).every((t) => t < left), isTrue);
    });

    test('one jumping fix does not cut a walk', () {
      final path = PathBuilder(origin)..walk(metres(200, 0));
      final t = path.t;
      path.points
        ..add(pointAt(metres(200, 30), t + 1000))
        ..add(pointAt(metres(202, 0), t + 2000));
      final rest = PathBuilder(metres(202, 0))..walk(metres(400, 0));
      path.points.addAll([
        for (final p in rest.points.skip(1)) p.withT(p.t + t + 2000),
      ]);
      expect(walkingSegments(path.build()), hasLength(1));
    });

    test('more than 60 s of silence cuts, a fix every 16 s does not', () {
      final slow = PathBuilder(origin, every: const Duration(seconds: 16))
        ..walk(metres(400, 0));
      expect(walkingSegments(slow.build()), hasLength(1));

      final cut = PathBuilder(origin)
        ..walk(metres(100, 0))
        ..wait(const Duration(seconds: 61))
        ..walk(metres(200, 0));
      expect(walkingSegments(cut.build()), hasLength(2));

      final kept = PathBuilder(origin)
        ..walk(metres(100, 0))
        ..wait(const Duration(seconds: 60))
        ..walk(metres(200, 0));
      expect(walkingSegments(kept.build()), hasLength(1));
    });

    test('a short interruption stays one inside the stretch', () {
      final path = PathBuilder(origin)..walk(metres(100, 0));
      path.breaks.add(path.points.length);
      path.walk(metres(200, 0));
      final parts = walkingSegments(path.build());
      expect(parts, hasLength(1));
      expect(parts.single.breaks, path.breaks);
    });

    test('nothing recorded, nothing found', () {
      final none = WalkTrack(startedAt: walkStart, points: const []);
      expect(walkingSegments(none), isEmpty);
      expect(newSpotCandidate(none), isNull);
      expect(
        fillCandidate(none, const WalkZone(center: origin, radiusM: 1)),
        isNull,
      );
      expect(walkingSegments(PathBuilder(origin).build()), isEmpty);
    });
  });

  group('fillCandidate', () {
    const zone = WalkZone(center: origin, radiusM: 100);

    test('keeps only the points at the spot; coming back is a break', () {
      final path = PathBuilder(metres(-140, 0))
        ..walk(metres(140, 0))
        ..walk(metres(300, 0)) // outside
        ..walk(metres(140, 0))
        ..walk(metres(-140, 0))
        ..walk(metres(-600, 0));
      final walk = fillCandidate(path.build(), zone)!;
      expect(walk.breaks, hasLength(1));
      expect(walk.points.every((p) => distanceM(p.at, origin) <= 150), isTrue);
      expect(walk.lengthM, closeTo(560, 40));
    });

    test('less than 200 m or 5 minutes is not worth asking', () {
      final short = PathBuilder(origin)..walk(metres(140, 0), kmh: 1);
      expect(short.build().activeTime, greaterThan(walkAskMinTime));
      expect(fillCandidate(short.build(), zone), isNull);
      final quick = PathBuilder(origin)
        ..walk(metres(140, 0), kmh: 6)
        ..walk(origin, kmh: 6);
      expect(quick.build().lengthM, greaterThan(walkAskMinM));
      expect(fillCandidate(quick.build(), zone), isNull);
    });

    test('a spot with borders is its borders, not its circle', () {
      final square = [
        metres(0, 0),
        metres(300, 0),
        metres(300, 300),
        metres(0, 300),
      ];
      final bordered = WalkZone(
        center: metres(150, 150),
        radiusM: 1000,
        borders: [square],
      );
      expect(bordered.holds(metres(150, 150)), isTrue);
      expect(bordered.holds(metres(150, -45)), isTrue);
      expect(bordered.holds(metres(150, -55)), isFalse);
      expect(bordered.holds(metres(345, 150)), isTrue);
      expect(bordered.holds(metres(355, 150)), isFalse);

      final path = PathBuilder(metres(-400, 150))..walk(metres(700, 150));
      final walk = fillCandidate(path.build(), bordered)!;
      expect(walk.lengthM, closeTo(400, 15));
    });

    test('the longest of several stretches', () {
      final path = PathBuilder(origin)
        ..loop(400)
        ..wait(const Duration(minutes: 2));
      final second = path.t;
      path.loop(600);
      final walk = fillCandidate(
        path.build(),
        const WalkZone(center: origin, radiusM: 500),
      )!;
      expect(walk.lengthM, closeTo(600, 10));
      expect(times(walk).first, greaterThanOrEqualTo(second));
    });
  });

  group('newSpotCandidate', () {
    test('straight through is not a place, around a lake is', () {
      final through = PathBuilder(origin)..walk(metres(1000, 0));
      expect(newSpotCandidate(through.build()), isNull);

      final around = PathBuilder(origin)..loop(600);
      final walk = newSpotCandidate(around.build())!;
      expect(walk.lengthM, closeTo(400, 15));
    });

    test('cuts 100 m from both ends of the session', () {
      final path = PathBuilder(metres(-300, 0))
        ..walk(origin)
        ..loop(900)
        ..walk(metres(-300, 0));
      final walk = newSpotCandidate(path.build())!;
      for (final p in walk.points) {
        expect(distanceM(p.at, metres(-300, 0)), greaterThan(95));
      }
    });

    test('after a ride the ends of the session are on the ride', () {
      final path = PathBuilder(metres(-3000, 0))
        ..walk(origin, kmh: 30)
        ..loop(600)
        ..walk(metres(-3000, 0), kmh: 30);
      expect(newSpotCandidate(path.build())!.lengthM, closeTo(600, 40));
    });

    test('a walk at the excluded spot is not a new place', () {
      final around = (PathBuilder(origin)..loop(600)).build();
      expect(
        newSpotCandidate(
          around,
          exclude: WalkZone(center: metres(95, 0), radiusM: 100),
        ),
        isNull,
      );
      expect(
        newSpotCandidate(
          around,
          exclude: WalkZone(center: metres(2000, 0), radiusM: 100),
        ),
        isNotNull,
      );
    });
  });
}
