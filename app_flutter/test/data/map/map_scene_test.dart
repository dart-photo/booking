import 'dart:async';

import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:photobooking/data/map/geo.dart';
import 'package:photobooking/data/map/latest_runner.dart';
import 'package:photobooking/data/map/map_scene.dart';

MapScene _scene({String label = 'a', bool tilted = false}) => MapScene(
  pins: [
    ScenePin(
      id: '1',
      at: const MapPoint(lat: 16, lng: 108),
      label: label,
      color: const Color(0xFF112233),
    ),
  ],
  areas: [
    const SceneArea(
      id: 'a',
      name: 'n',
      color: Color(0xFF000000),
      ring: [MapPoint(lat: 1, lng: 2), MapPoint(lat: 3, lng: 4)],
    ),
  ],
  lines: [
    const SceneLine(
      id: 'l',
      points: [MapPoint(lat: 1, lng: 2)],
      color: Color(0xFF000000),
    ),
  ],
  circles: [
    const SceneCircle(
      center: MapPoint(lat: 1, lng: 2),
      radiusM: 5,
      color: Color(0xFF000000),
    ),
  ],
  tilted: tilted,
);

void main() {
  test('MapScene compares by content', () {
    expect(_scene(), _scene());
    expect(_scene().hashCode, _scene().hashCode);
    expect(_scene(), isNot(_scene(label: 'b')));
    expect(_scene(), isNot(_scene(tilted: true)));
  });

  group('changedFrom', () {
    const color = Color(0xFF000000);
    const at = MapPoint(lat: 1, lng: 2);
    const block = SceneBlock(
      id: 'b',
      ring: [at, at, at],
      color: color,
      heightM: 6,
    );
    ScenePin pin(String label, [double? h]) =>
        ScenePin(id: 'p', at: at, label: label, color: color, extrudeM: h);

    test('everything at first, nothing for an equal scene', () {
      expect(_scene().changedFrom(null), SceneLayer.values.toSet());
      expect(_scene().changedFrom(_scene()), isEmpty);
      expect(_scene(tilted: true).changedFrom(_scene()), isEmpty);
    });

    test('names only the layers whose content differs', () {
      expect(_scene(label: 'b').changedFrom(_scene()), {SceneLayer.pins});
      expect(const MapScene(blocks: [block]).changedFrom(const MapScene()), {
        SceneLayer.blocks,
      });
    });

    test('the user moving or turning redraws only their own pin', () {
      ScenePin me(double lat, [double? heading]) => ScenePin(
        id: 'me',
        at: MapPoint(lat: lat, lng: 2),
        label: '',
        color: color,
        style: PinStyle.gps,
        headingDeg: heading,
      );
      MapScene at(ScenePin me) => MapScene(pins: [pin('a', 4), me]);
      expect(at(me(1)).changedFrom(at(me(1))), isEmpty);
      expect(at(me(2)).changedFrom(at(me(1))), {SceneLayer.gps});
      expect(at(me(1, 90)).changedFrom(at(me(1))), {SceneLayer.gps});
      expect(at(me(1)).placePins.map((p) => p.id), ['p']);
      expect(at(me(1)).gpsPins.map((p) => p.id), ['me']);
    });

    test('a pin drawn as a column redraws the blocks too', () {
      expect(
        MapScene(pins: [pin('a')]).changedFrom(MapScene(pins: [pin('a', 4)])),
        {SceneLayer.pins, SceneLayer.blocks},
      );
    });

    test('blocks are part of equality', () {
      expect(const MapScene(blocks: [block]), const MapScene(blocks: [block]));
      expect(const MapScene(blocks: [block]), isNot(const MapScene()));
    });
  });

  test('LatestRunner runs one at a time and keeps only the latest', () async {
    final gates = <Completer<void>>[];
    final ran = <int>[];
    var active = 0;
    var maxActive = 0;
    final runner = LatestRunner<int>((v) async {
      active++;
      if (active > maxActive) maxActive = active;
      ran.add(v);
      final g = Completer<void>();
      gates.add(g);
      await g.future;
      active--;
    });
    final done = [runner.run(1), runner.run(2), runner.run(3), runner.run(4)];
    await Future<void>.delayed(Duration.zero);
    expect(ran, [1]);
    gates[0].complete();
    await Future<void>.delayed(Duration.zero);
    expect(ran, [1, 4]);
    gates[1].complete();
    await Future.wait(done);
    expect(maxActive, 1);
    expect(ran, [1, 4]);
  });

  test('LatestRunner survives a failing run', () async {
    final ran = <int>[];
    final runner = LatestRunner<int>((v) async {
      ran.add(v);
      if (v == 1) throw StateError('x');
    });
    await runner.run(1);
    await runner.run(2);
    expect(ran, [1, 2]);
  });
}
