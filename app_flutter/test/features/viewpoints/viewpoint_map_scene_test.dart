import 'dart:ui' show Color;

import 'package:flutter_test/flutter_test.dart';
import 'package:photobooking/data/map/geo.dart';
import 'package:photobooking/data/map/map_scene.dart';
import 'package:photobooking/data/viewpoints/viewpoint.dart';
import 'package:photobooking/features/spots/spot_shape_scene.dart';
import 'package:photobooking/features/viewpoints/viewpoint_map_scene.dart';

import '../../support/viewpoints_world.dart';

const _shape = Color(0xFF3355FF);

void main() {
  final baNa = ViewpointsWorld.baNa();
  final aeon = ViewpointsWorld.aeon();

  test('architecture is drawn as blocks, a broken ring left out', () {
    const p = MapPoint(lat: 16, lng: 108);
    final blocks = architectureBlocks('s', [
      [p, p, p],
      [p, p],
    ], _shape);
    expect(blocks.single.id, 'arch:s:0');
    expect(blocks.single.heightM, kUnknownBlockHeightM);
  });

  group('buildCustomerScene outdoors (Bà Nà)', () {
    test('five zone areas, eight pins, clustered and shaded', () {
      final s = buildCustomerScene(
        baNa,
        const MapFilter(),
        tilted: false,
        shapeColor: _shape,
      );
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
        shapeColor: _shape,
      );
      expect(
        s.pins.map((p) => p.id),
        unorderedEquals(['vp_linhung', 'vp_chuong']),
      );
    });

    test('no extrusion outdoors even when tilted', () {
      final s = buildCustomerScene(
        baNa,
        const MapFilter(),
        tilted: true,
        shapeColor: _shape,
      );
      expect(s.tilted, isTrue);
      expect(s.pins.every((p) => p.extrudeM == null), isTrue);
    });
  });

  test('buildCustomerScene draws borders under the zones and every path', () {
    final data = ViewpointsWorld.withBorders(baNa);
    final s = buildCustomerScene(
      data,
      const MapFilter(),
      tilted: false,
      shapeColor: _shape,
    );
    expect(s.areas, hasLength(7));
    expect(s.areas.take(2).map((a) => a.id), ['border:s1:0', 'border:s1:1']);
    expect(s.areas.take(2).every((a) => a.color == _shape), isTrue);
    expect(s.areas[2].id, 'z_cv');
    expect(s.lines.map((l) => l.id), [
      for (final p in data.layout.paths) 'path:${p.id}',
    ]);
    expect(s.lines, isNotEmpty);
    expect(
      buildCustomerScene(
        data,
        const MapFilter(),
        tilted: false,
        shapeColor: _shape,
        showPaths: false,
      ).lines,
      isEmpty,
    );
  });

  group('buildCustomerScene indoors (Aeon)', () {
    test('a floored spot keeps its borders and hides the zones', () {
      final s = buildCustomerScene(
        ViewpointsWorld.withBorders(aeon),
        const MapFilter(),
        tilted: false,
        shapeColor: _shape,
      );
      expect(s.areas.map((a) => a.id), ['border:s2:0', 'border:s2:1']);
    });

    test('defaultFloor is T3 (tie with T1 goes to the higher floor)', () {
      expect(defaultFloor(aeon), 'T3');
      expect(defaultFloor(baNa), isNull);
    });

    test('selected floor bold, others dimmed, null-floor pins everywhere', () {
      final s = buildCustomerScene(
        aeon,
        const MapFilter(floorCode: 'T3'),
        tilted: false,
        shapeColor: _shape,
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
          shapeColor: _shape,
        ).pins.firstWhere((p) => p.id == 'vp_nofloor');
        expect(p.style, PinStyle.normal, reason: code);
      }
    });

    test('all floors draws every pin normal', () {
      final s = buildCustomerScene(
        aeon,
        const MapFilter(allFloors: true),
        tilted: false,
        shapeColor: _shape,
      );
      expect(s.pins.every((p) => p.style == PinStyle.normal), isTrue);
    });

    test('tilted extrudes pins at their floor height', () {
      final s = buildCustomerScene(
        aeon,
        const MapFilter(floorCode: 'T3'),
        tilted: true,
        shapeColor: _shape,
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
