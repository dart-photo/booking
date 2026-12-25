import 'package:flutter/painting.dart' show Color;
import 'package:flutter_test/flutter_test.dart';
import 'package:photobooking/data/location/location_repository.dart';
import 'package:photobooking/data/map/geo.dart';
import 'package:photobooking/data/viewpoints/viewpoint.dart';
import 'package:photobooking/data/viewpoints/viewpoint_rules.dart';

final _now = DateTime.utc(2026, 12, 1, 7);
const _c = MapPoint(lat: 15.9977, lng: 107.9881);

MapPoint _north(MapPoint p, double m) =>
    MapPoint(lat: p.lat + m / GeoBounds.metersPerDegree, lng: p.lng);

LocationFix _fix(double acc, {double dNorth = 0, int agoS = 0}) {
  final p = _north(_c, dNorth);
  return LocationFix(
    lat: p.lat,
    lng: p.lng,
    accuracyM: acc,
    at: _now.subtract(Duration(seconds: agoS)),
  );
}

void main() {
  group('chooseFix', () {
    test('drops a 300 m jump among four 8 m fixes', () {
      final jump = _fix(8, dNorth: 300);
      final r = chooseFix([
        _fix(8, agoS: 4),
        _fix(8, agoS: 3),
        jump,
        _fix(8, agoS: 2),
        _fix(8, agoS: 1),
      ], _now);
      expect(r.fix, isNot(same(jump)));
      expect(
        distanceM(MapPoint(lat: r.fix!.lat, lng: r.fix!.lng), _c),
        lessThan(1),
      );
      expect(r.quality, FixQuality.good);
    });

    test('three 8 m fixes are good', () {
      final r = chooseFix([_fix(8, agoS: 2), _fix(8, agoS: 1), _fix(8)], _now);
      expect(r.quality, FixQuality.good);
    });

    test('only a 40 m fix is weak', () {
      final r = chooseFix([_fix(40)], _now);
      expect(r.quality, FixQuality.weak);
      expect(r.fix!.accuracyM, 40);
    });

    test('fixes older than 10 s give none', () {
      final r = chooseFix([_fix(5, agoS: 11), _fix(5, agoS: 30)], _now);
      expect(r.fix, isNull);
      expect(r.quality, FixQuality.none);
    });

    test('fixes worse than 200 m are not used', () {
      expect(chooseFix([_fix(250)], _now).quality, FixQuality.none);
    });

    test('ties go to the newest', () {
      final older = _fix(8, agoS: 5);
      final newer = _fix(8, agoS: 1);
      expect(chooseFix([older, newer], _now).fix, same(newer));
      expect(chooseFix([newer, older], _now).fix, same(newer));
    });

    test('the most accurate wins over a newer one', () {
      final good = _fix(5, agoS: 6);
      expect(chooseFix([good, _fix(20, agoS: 1)], _now).fix, same(good));
    });

    test('an empty list gives none', () {
      expect(chooseFix(const [], _now).quality, FixQuality.none);
    });
  });

  group('withinSpot', () {
    const spot = ViewpointSpotRef(
      id: 's1',
      name: 'Bà Nà',
      center: _c,
      radiusM: 1000,
    );

    test('radius + 300 boundary', () {
      expect(withinSpot(_north(_c, 1299), spot), isTrue);
      expect(withinSpot(_north(_c, 1301), spot), isFalse);
    });
  });

  group('suggestZone', () {
    SpotZone zone(String id, MapPoint c, double half) => SpotZone(
      id: id,
      name: id,
      color: const Color(0xFF000000),
      area: [
        MapPoint(lat: c.lat - half, lng: c.lng - half),
        MapPoint(lat: c.lat - half, lng: c.lng + half),
        MapPoint(lat: c.lat + half, lng: c.lng + half),
        MapPoint(lat: c.lat + half, lng: c.lng - half),
      ],
    );
    final a = zone('a', _c, 0.0005);
    final b = zone('b', MapPoint(lat: _c.lat, lng: _c.lng + 0.01), 0.0005);

    test('picks the zone containing the point', () {
      expect(suggestZone(_c, [b, a])!.id, 'a');
    });

    test('else the nearest edge', () {
      final p = MapPoint(lat: _c.lat, lng: _c.lng + 0.0015);
      expect(suggestZone(p, [a, b])!.id, 'a');
      final q = MapPoint(lat: _c.lat, lng: _c.lng + 0.008);
      expect(suggestZone(q, [a, b])!.id, 'b');
    });

    test('zones without an area are ignored', () {
      const empty = SpotZone(
        id: 'e',
        name: 'e',
        color: Color(0xFF000000),
        area: [],
      );
      expect(suggestZone(_c, [empty]), isNull);
    });
  });

  group('nearestApproved', () {
    test('returns the 22 m one, null at 31 m', () {
      final near = (id: 'n', name: 'Gần', point: _north(_c, 22));
      final far = (id: 'f', name: 'Xa', point: _north(_c, 60));
      final r = nearestApproved(_c, [far, near])!;
      expect(r.id, 'n');
      expect(r.meters, closeTo(22, 0.5));
      expect(
        nearestApproved(_c, [(id: 'x', name: 'X', point: _north(_c, 31))]),
        isNull,
      );
    });
  });
}
