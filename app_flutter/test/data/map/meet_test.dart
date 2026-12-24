import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:photobooking/data/map/geo.dart';
import 'package:photobooking/data/map/map_scene.dart';
import 'package:photobooking/data/map/meet.dart';

const _origin = MapPoint(lat: 10.7845, lng: 106.7075);
final _now = DateTime.utc(2026, 12, 24, 8);

/// A person [north] metres north of the meeting place.
MeetPerson _at(
  double north, {
  double accuracyM = 5,
  Duration age = Duration.zero,
  double? heightM,
}) => MeetPerson(
  at: MapPoint(
    lat: _origin.lat + north / GeoBounds.metersPerDegree,
    lng: _origin.lng,
  ),
  accuracyM: accuracyM,
  seenAt: _now.subtract(age),
  heightM: heightM,
);

void main() {
  group('meetStatus', () {
    test('far, near and together by distance', () {
      expect(meetStatus(_at(0), _at(301), _now).range, MeetRange.far);
      final near = meetStatus(_at(0), _at(299), _now);
      expect(near.range, MeetRange.near);
      expect(near.distanceM, closeTo(299, .5));
      expect(meetStatus(_at(0), _at(14), _now).range, MeetRange.together);
    });

    test('poor GPS widens "together", but never past 40 m', () {
      MeetRange at(double m) =>
          meetStatus(_at(0, accuracyM: 15), _at(m, accuracyM: 15), _now).range;
      expect(at(29), MeetRange.together);
      expect(at(31), MeetRange.near);
      expect(
        meetStatus(_at(0, accuracyM: 90), _at(41, accuracyM: 90), _now).range,
        MeetRange.near,
      );
    });

    test('an old position of either side is stale and never "together"', () {
      const old = Duration(seconds: 31);
      final theirs = meetStatus(_at(0), _at(5, age: old), _now);
      expect(theirs.stale, isTrue);
      expect(theirs.range, MeetRange.near);
      expect(meetStatus(_at(0, age: old), _at(5), _now).stale, isTrue);
      expect(meetStatus(_at(0), _at(5), _now).stale, isFalse);
    });

    test('another level is not "together", and says how far up or down', () {
      final up = meetStatus(_at(0, heightM: 0), _at(3, heightM: 12), _now);
      expect(up.climbM, 12);
      expect(up.range, MeetRange.near);
      final down = meetStatus(_at(0, heightM: 12), _at(3, heightM: 0), _now);
      expect(down.climbM, -12);
      final same = meetStatus(_at(0, heightM: 4), _at(3, heightM: 4), _now);
      expect(same.climbM, 0);
      expect(same.range, MeetRange.together);
      expect(meetStatus(_at(0), _at(3, heightM: 4), _now).climbM, isNull);
    });
  });

  group('buildMeetScene', () {
    const blocks = [
      SceneBlock(
        id: 'b',
        ring: [_origin, MapPoint(lat: 10.785, lng: 106.708), _origin],
        color: Color(0xFFA65A35),
        heightM: 12,
      ),
    ];
    MapScene build({MeetPerson? other}) => buildMeetScene(
      me: _at(0, accuracyM: 8),
      other: other,
      meLabel: 'Bạn',
      otherLabel: 'Khách',
      meColor: const Color(0xFF0000FF),
      otherColor: const Color(0xFF00FF00),
      blocks: blocks,
    );

    test('two labelled people with their GPS error, blocks, tilted', () {
      final s = build(other: _at(50, accuracyM: 20));
      expect(s.pins.map((p) => p.label), ['Bạn', 'Khách']);
      expect(s.circles.map((c) => c.radiusM), [8, 20]);
      expect(s.blocks, blocks);
      expect(s.tilted, isTrue);
      expect(s.clusterPins, isFalse);
      expect(s.hillshade, isFalse);
    });

    test('works before the other side shares a position', () {
      final s = build();
      expect(s.pins.single.id, 'me');
      expect(s.circles, hasLength(1));
    });

    test('a move changes only what follows people', () {
      expect(build(other: _at(40)).changedFrom(build(other: _at(50))), {
        SceneLayer.pins,
        SceneLayer.circles,
      });
    });
  });

  test('meetFrame holds both people and is never tighter than 40 m around', () {
    final a = _at(0).at, b = _at(120).at;
    final wide = meetFrame(a, b);
    expect(wide.contains(a) && wide.contains(b), isTrue);
    final tight = meetFrame(a, a);
    expect(
      distanceM(
        MapPoint(lat: tight.south, lng: a.lng),
        MapPoint(lat: tight.north, lng: a.lng),
      ),
      closeTo(80, 1),
    );
  });
}
