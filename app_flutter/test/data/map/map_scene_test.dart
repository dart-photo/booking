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
