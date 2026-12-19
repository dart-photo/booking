import 'package:flutter_test/flutter_test.dart';
import 'package:photobooking/data/map/map_scene.dart';
import 'package:photobooking/data/viewpoints/viewpoint.dart';
import 'package:photobooking/features/viewpoints/viewpoint_map_scene.dart';

import '../../support/viewpoints_world.dart';

void main() {
  final baNa = ViewpointsWorld.baNa();
  final aeon = ViewpointsWorld.aeon();

  group('buildCustomerScene outdoors (Bà Nà)', () {
    test('five zone areas, eight pins, clustered and shaded', () {
      final s = buildCustomerScene(baNa, const MapFilter(), tilted: false);
      expect(s.areas, hasLength(5));
      expect(s.pins, hasLength(8));
      expect(s.clusterPins, isTrue);
      expect(s.hillshade, isTrue);
      expect(s.tilted, isFalse);
      expect(
        s.pins.firstWhere((p) => p.id == ViewpointsWorld.caoVangId).label,
        '1.411 m · Cầu Vàng',
      );
      expect(s.pins.every((p) => p.style == PinStyle.normal), isTrue);
    });

    test('a zone filter keeps only that zone', () {
      final s = buildCustomerScene(
        baNa,
        const MapFilter(zoneId: 'z_tl'),
        tilted: false,
      );
      expect(
        s.pins.map((p) => p.id),
        unorderedEquals(['vp_linhung', 'vp_chuong']),
      );
    });

    test('no extrusion outdoors even when tilted', () {
      final s = buildCustomerScene(baNa, const MapFilter(), tilted: true);
      expect(s.tilted, isTrue);
      expect(s.pins.every((p) => p.extrudeM == null), isTrue);
    });
  });

  group('buildCustomerScene indoors (Aeon)', () {
    test('defaultFloor is T3 (tie with T1 goes to the higher floor)', () {
      expect(defaultFloor(aeon), 'T3');
      expect(defaultFloor(baNa), isNull);
    });

    test('selected floor bold, others dimmed, null-floor pins everywhere', () {
      final s = buildCustomerScene(
        aeon,
        const MapFilter(floorCode: 'T3'),
        tilted: false,
      );
      expect(s.areas, isEmpty);
      final t3 = s.pins.firstWhere((p) => p.id == 'vp_kinh3');
      expect(t3.style, PinStyle.normal);
      expect(t3.label, 'T3 · Cầu kính nhìn giếng trời');
      final t1 = s.pins.firstWhere((p) => p.id == 'vp_t1');
      expect(t1.style, PinStyle.dimmed);
      expect(t1.label, 'T1');
      final gate = s.pins.firstWhere((p) => p.id == 'vp_nofloor');
      expect(gate.style, PinStyle.normal);
      for (final code in ['T1', 'T3', 'B1']) {
        final p = buildCustomerScene(
          aeon,
          MapFilter(floorCode: code),
          tilted: false,
        ).pins.firstWhere((p) => p.id == 'vp_nofloor');
        expect(p.style, PinStyle.normal, reason: code);
      }
    });

    test('all floors draws every pin normal', () {
      final s = buildCustomerScene(
        aeon,
        const MapFilter(allFloors: true),
        tilted: false,
      );
      expect(s.pins.every((p) => p.style == PinStyle.normal), isTrue);
    });

    test('tilted extrudes pins at their floor height', () {
      final s = buildCustomerScene(
        aeon,
        const MapFilter(floorCode: 'T3'),
        tilted: true,
      );
      expect(s.pins.firstWhere((p) => p.id == 'vp_kinh3').extrudeM, 13.5);
      expect(s.pins.firstWhere((p) => p.id == 'vp_t1').extrudeM, 4.5);
      expect(s.pins.firstWhere((p) => p.id == 'vp_nofloor').extrudeM, isNull);
    });
  });

  group('sortViewpoints', () {
    final floors = baNa.layout.floors;
    final now = DateTime.utc(2026, 10, 15, 11); // 18:00 in Vietnam

    test('highest ignores pins', () {
      final r = sortViewpoints(
        baNa.viewpoints,
        VpSort.highest,
        nowUtc: now,
        floors: floors,
      );
      expect(r.first.id, 'vp_linhphong');
    });

    test('nearMe puts the closest first', () {
      final saintDenis = baNa.viewpoints.firstWhere(
        (v) => v.id == 'vp_saintdenis',
      );
      final r = sortViewpoints(
        baNa.viewpoints,
        VpSort.nearMe,
        me: saintDenis.point,
        nowUtc: now,
        floors: floors,
      );
      expect(r.first.id, 'vp_saintdenis');
    });

    test('nearMe without a position falls back to highest', () {
      final r = sortViewpoints(
        baNa.viewpoints,
        VpSort.nearMe,
        nowUtc: now,
        floors: floors,
      );
      expect(r.first.id, 'vp_linhphong');
    });

    test('bestNow at 18:00 puts sunset rows first', () {
      final r = sortViewpoints(
        baNa.viewpoints,
        VpSort.bestNow,
        nowUtc: now,
        floors: floors,
      );
      expect(r.take(2).map((v) => v.id), ['vp_linhphong', 'vp_phap']);
      expect(r.first.bestTimes, contains(BestTime.sunset));
    });
  });

  test('elevationRange', () {
    expect(elevationRange(baNa.viewpoints), (min: 1387, max: 1488));
    expect(elevationRange(aeon.viewpoints), isNull);
  });
}
